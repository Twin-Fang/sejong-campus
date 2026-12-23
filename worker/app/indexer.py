"""저장된 공지를 잘라 임베딩하고 Spring에 넘긴다. 한 번만 실행: python -m app.indexer"""

import asyncio
import logging
import os

import httpx

from app import ai

logger = logging.getLogger(__name__)

CHUNK_SIZE = 800
CHUNK_OVERLAP = 100
# 한 요청에 묶는 공지 수. Spring이 한 번에 64건을 주므로 요청 8개가 동시에 나간다
GROUP_SIZE = 8
INDEX_INTERVAL_SECONDS = 60
TIMEOUT_SECONDS = 30


def is_collecting(settings: dict[str, str]) -> bool:
    """자동 수집을 켰는지. 관리자가 정하지 않았으면 환경 변수를 따른다."""
    return settings.get("crawl.enabled", os.environ.get("CRAWL_ENABLED")) == "true"


def split(title: str, content: str) -> list[str]:
    # 이미지로만 된 공지는 본문이 없어 제목으로라도 찾게 한다
    text = content.strip() or title
    step = CHUNK_SIZE - CHUNK_OVERLAP
    pieces = [text[start : start + CHUNK_SIZE] for start in range(0, max(len(text) - CHUNK_OVERLAP, 1), step)]
    return [piece for piece in pieces if piece.strip()]


async def index_notices(spring: httpx.AsyncClient, notices: list[dict]) -> int:
    """공지 여러 건의 조각을 한 요청으로 임베딩해 저장하고, 저장한 공지 수를 돌려준다."""
    try:
        chunks_by_notice = [split(notice["title"], notice["content"]) for notice in notices]
        documents = [
            (notice["title"], chunk) for notice, chunks in zip(notices, chunks_by_notice, strict=True) for chunk in chunks
        ]
        embeddings = iter(await asyncio.to_thread(ai.embed_documents, documents))
        for notice, chunks in zip(notices, chunks_by_notice, strict=True):
            body = [{"content": chunk, "embedding": next(embeddings)} for chunk in chunks]
            (await spring.put(f"/api/internal/notices/{notice['id']}/chunks", json=body)).raise_for_status()
        return len(notices)
    except Exception:
        if len(notices) == 1:
            logger.exception("공지 임베딩 실패: %s", notices[0]["id"])
            return 0
    # 한 건 때문에 묶음 전체가 막히지 않게 하나씩 다시 보낸다
    return sum([await index_notices(spring, [notice]) for notice in notices])


async def index() -> None:
    async with httpx.AsyncClient(
        base_url=os.environ["SPRING_BASE_URL"],
        headers={"X-API-Key": os.environ["WORKER_API_KEY"]},
        timeout=TIMEOUT_SECONDS,
    ) as spring:
        while True:
            response = await spring.get("/api/internal/notices/unembedded")
            response.raise_for_status()
            notices = response.json()
            groups = [notices[start : start + GROUP_SIZE] for start in range(0, len(notices), GROUP_SIZE)]
            indexed_count = sum(await asyncio.gather(*(index_notices(spring, group) for group in groups)))
            # 남은 공지가 없거나 모두 실패했으면 다음 주기로 넘긴다
            if indexed_count == 0:
                return
            logger.info("공지 임베딩 %d건 저장", indexed_count)


async def index_periodically() -> None:
    while True:
        try:
            if is_collecting(await asyncio.to_thread(ai.load_settings)):
                await index()
        except Exception:
            logger.exception("공지 임베딩 실패")
        await asyncio.sleep(INDEX_INTERVAL_SECONDS)


if __name__ == "__main__":
    logging.basicConfig(level=logging.INFO)
    asyncio.run(index())
