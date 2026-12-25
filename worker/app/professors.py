"""학과 교수진 페이지를 수집해 임베딩하고 Spring에 넘긴다. 한 번만 실행: python -m app.professors"""

import asyncio
import logging
import os
from datetime import UTC, datetime, timedelta

import httpx
from bs4 import BeautifulSoup, Tag

from app import ai
from app.crawler import TIMEOUT_SECONDS, USER_AGENT, wait_for_spring
from app.indexer import is_collecting
from app.phdkim import link_professors, list_people
from app.site import fetch
from app.sources import DEPARTMENTS, DEPT

logger = logging.getLogger(__name__)

COLLECT_INTERVAL = timedelta(days=7)
# 수집할 때가 됐는지 이 간격으로 확인한다. 실패했을 때 다시 시도하는 간격이기도 하다
CHECK_INTERVAL_SECONDS = 60 * 60
EMBEDDING_BATCH_SIZE = 32


def read_text(entry: Tag, selector: str) -> str:
    element = entry.select_one(selector)
    text = " ".join(element.get_text(" ").split()) if element else ""
    # 학과 페이지는 빈 칸을 "-"로 채운다
    return text if any(character.isalnum() for character in text) else ""


def parse_professor(entry: Tag, department: str, source_url: str) -> tuple[str, dict]:
    """같은 사람인지 가리는 키와 교수 정보. 이메일은 키로만 쓰고 정보에는 넣지 않는다."""
    name_tag = entry.select_one(".b-professor-name > p")
    for label in name_tag.select(".label"):
        label.decompose()
    name = " ".join(name_tag.get_text(" ").split())
    # 세부 전공이 없으면 직급 한 칸만 있다
    *majors, position = [" ".join(item.get_text(" ").split()) for item in entry.select(".b-professor-name > ul > li")]
    office = read_text(entry, ".b-location")
    homepage = entry.select_one(".b-professor-link a.homepage[href^=http]")
    return read_text(entry, ".b-email").lower() or f"{name} {office}", {
        "name": name,
        "position": position,
        "department": department,
        "major": " ".join(majors),
        "researchField": read_text(entry, ".b-professor-field > p"),
        "office": office,
        "degree": read_text(entry, ".b-professor-degree > p"),
        "homepageUrl": homepage["href"] if homepage else None,
        "sourceUrl": source_url,
    }


def to_document(professor: dict) -> tuple[str, str]:
    lines = [professor["department"], professor["major"], professor["researchField"]]
    return f"{professor['name']} {professor['position']}", "\n".join(filter(None, lines))


async def collect() -> list[dict]:
    """한 곳이라도 읽지 못하면 예외를 낸다. 일부만 모아 교체하면 나머지 학과의 교수가 사라지기 때문이다."""
    professors: dict[str, dict] = {}
    async with httpx.AsyncClient(headers={"User-Agent": USER_AGENT}, timeout=TIMEOUT_SECONDS) as site:
        for slug, department in DEPARTMENTS.items():
            url = f"{DEPT}/{slug}/intro/professor.do"
            entries = BeautifulSoup(await fetch(site, url), "html.parser").select("#proShow > li")
            if not entries:
                raise ValueError(f"교수 목록을 찾지 못했습니다: {url}")
            for entry in entries:
                key, professor = parse_professor(entry, department, url)
                known = professors.get(key)
                if known is None:
                    professors[key] = professor
                elif department not in known["department"].split(", "):
                    professors[key] = {**known, "department": f"{known['department']}, {department}"}
    return list(professors.values())


def embed_professors(professors: list[dict]) -> list[dict]:
    documents = [to_document(professor) for professor in professors]
    embeddings = [
        embedding
        for start in range(0, len(documents), EMBEDDING_BATCH_SIZE)
        for embedding in ai.embed_documents(documents[start : start + EMBEDDING_BATCH_SIZE])
    ]
    return [
        {**professor, "embedding": embedding} for professor, embedding in zip(professors, embeddings, strict=True)
    ]


async def add_phdkim_links(professors: list[dict]) -> list[dict]:
    """김박사넷을 읽지 못해도 교수 정보는 그대로 저장한다."""
    try:
        async with httpx.AsyncClient(headers={"User-Agent": USER_AGENT}, timeout=TIMEOUT_SECONDS) as site:
            return link_professors(professors, await list_people(site))
    except Exception:
        logger.exception("김박사넷 주소 찾기 실패")
        return professors


def spring_client() -> httpx.AsyncClient:
    return httpx.AsyncClient(
        base_url=os.environ["SPRING_BASE_URL"],
        headers={"X-API-Key": os.environ["WORKER_API_KEY"]},
        timeout=TIMEOUT_SECONDS,
    )


async def refresh(spring: httpx.AsyncClient) -> None:
    professors = await asyncio.to_thread(embed_professors, await add_phdkim_links(await collect()))
    (await spring.put("/api/internal/professors", json=professors)).raise_for_status()
    logger.info("교수 %d명 저장", len(professors))


async def is_due(spring: httpx.AsyncClient) -> bool:
    """마지막 수집 시각은 Spring이 안다. 워커를 다시 배포할 때마다 새로 모으지 않기 위해서다."""
    response = await spring.get("/api/internal/professors/collected-at")
    response.raise_for_status()
    collected_at = response.json()["collectedAt"]
    return collected_at is None or datetime.now(UTC) - datetime.fromisoformat(collected_at) >= COLLECT_INTERVAL


async def refresh_periodically() -> None:
    async with spring_client() as spring:
        while True:
            await wait_for_spring(spring)
            try:
                if is_collecting(await asyncio.to_thread(ai.load_settings)) and await is_due(spring):
                    await refresh(spring)
            except Exception:
                logger.exception("교수 수집 실패")
            await asyncio.sleep(CHECK_INTERVAL_SECONDS)


async def main() -> None:
    async with spring_client() as spring:
        await refresh(spring)


if __name__ == "__main__":
    logging.basicConfig(level=logging.INFO)
    asyncio.run(main())
