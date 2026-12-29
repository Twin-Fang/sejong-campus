"""학교 누리집의 안내 쪽(학사 안내, 장학, 부서 소개 등), 규정집, 수강편람을 수집해 임베딩하고 Spring에 넘긴다.

한 번만 실행: python -m app.school_pages [누리집 주소 ...]
"""

import asyncio
import io
import logging
import sys
from collections import defaultdict
from datetime import UTC, datetime, timedelta
from urllib.parse import urljoin, urlsplit

import httpx
from bs4 import BeautifulSoup, Tag
from pypdf import PdfReader

from app import ai, handbook
from app.crawler import TIMEOUT_SECONDS, USER_AGENT, wait_for_spring
from app.indexer import is_collecting, split
from app.professors import spring_client
from app.site import LoginRequiredError, extract_text, fetch, request
from app.sources import BOARDS, WWW

logger = logging.getLogger(__name__)

# 쪽마다 이만큼 지나면 다시 읽는다. 워커를 다시 배포해도 읽은 쪽부터 다시 읽지 않는다
COLLECT_INTERVAL = timedelta(days=7)
CHECK_INTERVAL_SECONDS = 24 * 60 * 60
EMBEDDING_BATCH_SIZE = 32
# 그림만 있는 쪽은 메뉴 이름만 남아 답에 쓸 것이 없다
MIN_CONTENT_LENGTH = 50
# 교수는 professors가 따로 모은다
SKIPPED_NAMES = ("index.do", "professor.do")
REGULATIONS_URL = f"{WWW}/kor/intro/regulation-overview.do"


def list_sites() -> list[str]:
    """공지를 모으는 누리집의 첫 화면. 주소의 첫 칸이 누리집 이름이다."""
    return list(dict.fromkeys(urljoin(board.url, f"/{urlsplit(board.url).path.split('/')[1]}/index.do") for board in BOARDS))


def find_pages(html: str, site_url: str) -> list[str]:
    """첫 화면의 메뉴에는 그 누리집의 모든 쪽이 있다."""
    root = site_url.removesuffix("index.do")
    links = (urljoin(site_url, link["href"].strip()) for link in BeautifulSoup(html, "html.parser").select("a[href]"))
    pages = dict.fromkeys(link.split("#")[0] for link in links if "?" not in link)
    return [page for page in pages if page.startswith(root) and page.endswith(".do") and not page.endswith(SKIPPED_NAMES)]


def is_board(body: Tag, url: str) -> bool:
    """글 목록이면 참. 학생이 쓴 글과 이름이 섞이지 않게 뺀다."""
    text = body.get_text()
    # 자주 묻는 질문은 게시판이어도 목록에 답이 함께 있다
    if "faq" in url and "작성자" not in text:
        return False
    return "등록된 글이 없습니다" in text or body.select_one("a[href*='articleNo=']") is not None


def parse_page(html: str, url: str) -> tuple[str, str] | None:
    """제목과 본문. 게시판과 내용이 없는 쪽이면 None이다."""
    soup = BeautifulSoup(html, "html.parser")
    body = soup.select_one(".cms-search, #cms-content")
    if body is None or soup.title is None or is_board(body, url):
        return None
    contact = soup.select_one(".bottom-contact-box")
    # 담당 부서의 전화번호는 본문 밖에 있을 수 있다
    parts = [extract_text(body)] + ([extract_text(contact)] if contact and body not in contact.parents else [])
    content = "\n".join(parts)
    if len(content) < MIN_CONTENT_LENGTH:
        return None
    return " ".join(soup.title.get_text().split()), content


def find_regulations(html: str) -> dict[str, str]:
    """규정 PDF의 주소와 이름. 줄마다 규정, 신·구대비표, 이력이 있어 규정만 고른다."""
    regulations = {}
    for row in BeautifulSoup(html, "html.parser").select("tr"):
        link = row.select_one("a[href$='_M.do']")
        name = " ".join(row.select_one("td, th").get_text().split())
        if link and "폐지" not in name:
            regulations[urljoin(REGULATIONS_URL, link["href"])] = f"{name} | 세종대학교 규정집"
    return regulations


def read_pdf(pdf: bytes) -> str:
    return "\n".join(page.extract_text() for page in PdfReader(io.BytesIO(pdf)).pages)


async def save_page(spring: httpx.AsyncClient, url: str, title: str, pieces: list[str]) -> None:
    embeddings = []
    for start in range(0, len(pieces), EMBEDDING_BATCH_SIZE):
        batch = [(title, piece) for piece in pieces[start : start + EMBEDDING_BATCH_SIZE]]
        embeddings += await asyncio.to_thread(ai.embed_documents, batch)
    chunks = [{"content": piece, "embedding": embedding} for piece, embedding in zip(pieces, embeddings, strict=True)]
    body = {"url": url, "title": title, "chunks": chunks}
    (await spring.put("/api/internal/school-pages", json=body)).raise_for_status()


async def list_fresh(spring: httpx.AsyncClient) -> set[str]:
    """읽은 지 얼마 안 된 쪽. 모으는 데 몇 시간이 걸려 누리집마다 새로 묻는다."""
    response = await spring.get("/api/internal/school-pages")
    response.raise_for_status()
    now = datetime.now(UTC)
    return {
        page["url"] for page in response.json() if now - datetime.fromisoformat(page["collectedAt"]) < COLLECT_INTERVAL
    }


async def collect_site(spring: httpx.AsyncClient, site: httpx.AsyncClient, site_url: str) -> int:
    """한 쪽을 읽지 못해도 나머지를 모은다. 못 읽은 쪽은 다음 확인 때 다시 읽는다."""
    try:
        pages = find_pages(await fetch(site, site_url), site_url)
    except httpx.HTTPError as error:
        logger.warning("누리집을 읽지 못했습니다: %s %s", site_url, type(error).__name__)
        return 0
    fresh = await list_fresh(spring)
    saved = 0
    for url in pages:
        if url in fresh:
            continue
        try:
            page = parse_page(await fetch(site, url), url)
            if page:
                title, content = page
                await save_page(spring, url, title, split(title, content))
                saved += 1
            else:
                logger.info("게시판이거나 글이 없어 건너뜀: %s", url)
        except LoginRequiredError:
            logger.info("로그인해야 볼 수 있어 건너뜀: %s", url)
        except Exception:
            logger.exception("안내 쪽을 저장하지 못했습니다: %s", url)
    logger.info("안내 쪽 %d개 저장: %s", saved, site_url)
    return saved


async def collect_regulations(spring: httpx.AsyncClient, site: httpx.AsyncClient) -> int:
    fresh = await list_fresh(spring)
    saved = 0
    for url, title in find_regulations(await fetch(site, REGULATIONS_URL)).items():
        if url in fresh:
            continue
        try:
            content = await asyncio.to_thread(read_pdf, (await request(site, url)).content)
            if len(content) >= MIN_CONTENT_LENGTH:
                await save_page(spring, url, title, split(title, content))
                saved += 1
            else:
                logger.info("글자가 없는 규정이라 건너뜀: %s", url)
        except Exception:
            logger.exception("규정을 저장하지 못했습니다: %s", url)
    logger.info("규정 %d개 저장", saved)
    return saved


async def save_handbook(spring: httpx.AsyncClient) -> int:
    fresh = await list_fresh(spring)
    pages = [page for page in handbook.load_pages() if page["url"] not in fresh]
    for page in pages:
        await save_page(spring, page["url"], page["title"], page["chunks"])
    logger.info("수강편람 %d쪽 저장", len(pages))
    return len(pages)


async def collect_host(spring: httpx.AsyncClient, site: httpx.AsyncClient, sites: list[str]) -> int:
    saved = sum([await collect_site(spring, site, site_url) for site_url in sites])
    if any(site_url.startswith(WWW) for site_url in sites):
        saved += await save_handbook(spring)
        saved += await collect_regulations(spring, site)
    return saved


async def refresh(spring: httpx.AsyncClient, sites: list[str]) -> None:
    hosts: defaultdict[str, list[str]] = defaultdict(list)
    for site_url in sites:
        hosts[urlsplit(site_url).hostname].append(site_url)
    async with httpx.AsyncClient(headers={"User-Agent": USER_AGENT}, timeout=TIMEOUT_SECONDS) as site:
        saved = await asyncio.gather(*(collect_host(spring, site, group) for group in hosts.values()))
    logger.info("안내 쪽 모두 %d개 저장", sum(saved))


async def refresh_pages_periodically() -> None:
    async with spring_client() as spring:
        while True:
            await wait_for_spring(spring)
            try:
                if is_collecting(await asyncio.to_thread(ai.load_settings)):
                    await refresh(spring, list_sites())
            except Exception:
                logger.exception("안내 쪽 수집 실패")
            await asyncio.sleep(CHECK_INTERVAL_SECONDS)


async def main() -> None:
    async with spring_client() as spring:
        await refresh(spring, sys.argv[1:] or list_sites())


if __name__ == "__main__":
    logging.basicConfig(level=logging.INFO)
    asyncio.run(main())
