"""세종대 공지 게시판을 수집해 Spring에 넘긴다. 한 번만 실행: python -m app.crawler [게시판 이름 ...]"""

import asyncio
import itertools
import logging
import os
import re
import sys
import time
from collections import defaultdict
from collections.abc import AsyncIterator
from contextlib import asynccontextmanager
from datetime import date, timedelta
from urllib.parse import parse_qs, urljoin, urlsplit

import httpx
from bs4 import BeautifulSoup, Tag
from fastapi import FastAPI

from app import ai
from app.analyzer import analyze_periodically
from app.indexer import index_periodically, is_collecting
from app.notice_rules import category_of, read_period
from app.sources import BOARDS, Board

logger = logging.getLogger(__name__)

USER_AGENT = "notice-collector/0.1"
# 한 사이트에는 한 번에 하나씩 이 간격으로 요청한다. 본교 등은 robots.txt에서 10초를 권하지만 전체 수집을 위해 줄였다(#48)
CRAWL_DELAY_SECONDS = 1
# 서버가 바쁘다고 하면 쉬었다가 한 번 더 요청한다
BUSY_STATUS_CODES = {429, 503}
BUSY_WAIT_SECONDS = 60
SPRING_WAIT_SECONDS = 30
# 설정이 바뀌었는지 이 간격으로 확인한다
SETTINGS_POLL_SECONDS = 60
TIMEOUT_SECONDS = 30
PAGE_SIZE = 100
# 모든 게시판에서 이 기간의 글을 먼저 모으고, 더 오래된 글은 그다음에 채운다
RECENT_DAYS = 180
CONTENT_SELECTOR = ".b-content-box, .view_cont, .board-detail-content, .board-article-body"
POSTED_DATE = re.compile(r"(20\d\d)[.-](\d\d)[.-](\d\d)")


def read_title(link: Tag) -> str:
    title = link.select_one(".b-title, .txt")
    if title:
        return title.get_text(" ", strip=True)
    if link.get("title"):
        return link["title"].removesuffix("자세히 보기").strip()
    for badge in link.select(".sr-only, [class*=badge]"):
        badge.decompose()
    return link.get_text(" ", strip=True)


def parse_list(html: str) -> dict[str, dict]:
    """사이트마다 꾸밈은 달라도 articleNo 링크와 날짜 칸이 있는 표인 점은 같다.

    고정글은 일반 목록에도 다시 나오므로 articleNo를 키로 모아 중복을 없앤다.
    """
    articles = {}
    for row in BeautifulSoup(html, "html.parser").select("tr"):
        link = row.select_one("a[href*='articleNo=']")
        # 제목에 적힌 날짜와 헷갈리지 않게 날짜만 있는 칸을 찾는다
        posted = next(filter(None, (POSTED_DATE.fullmatch(text) for text in row.stripped_strings)), None)
        if link is None or posted is None:
            continue
        article_no = parse_qs(urlsplit(link["href"]).query)["articleNo"][0]
        writer = row.select_one(".b-writer, .writer")
        articles[article_no] = {
            "articleNo": article_no,
            "title": read_title(link),
            "department": writer.get_text(strip=True) if writer else "",
            "publishedAt": "-".join(posted.groups()),
        }
    if not articles and "등록된 글이 없습니다" not in html:
        raise ValueError("목록에서 게시글을 찾지 못했습니다")
    return articles


def extract_text(content: Tag) -> str:
    # 인라인 태그에서 문장이 끊기지 않게 블록 태그 끝에서만 줄을 바꾼다
    for block in content.select("br, p, div, li, tr, h1, h2, h3, h4, h5, h6"):
        block.append("\n")
    for cell in content.select("td, th"):
        cell.append(" ")
    lines = (" ".join(line.split()) for line in content.get_text().splitlines())
    return "\n".join(line for line in lines if line)


def parse_detail(html: str, url: str) -> dict:
    soup = BeautifulSoup(html, "html.parser")
    content = soup.select_one(CONTENT_SELECTOR)
    if content is None:
        raise ValueError("본문 영역을 찾지 못했습니다")
    return {
        "content": extract_text(content),
        "attachments": [
            {"name": link.get_text(strip=True), "url": urljoin(url, link["href"])}
            for link in soup.select(".b-file-box a[href]")
        ],
    }


async def fetch(site: httpx.AsyncClient, url: str) -> str:
    await asyncio.sleep(CRAWL_DELAY_SECONDS)
    response = await site.get(url)
    if response.status_code in BUSY_STATUS_CODES:
        logger.warning("%d 응답이라 %d초 쉼: %s", response.status_code, BUSY_WAIT_SECONDS, url)
        await asyncio.sleep(BUSY_WAIT_SECONDS)
        response = await site.get(url)
    response.raise_for_status()
    return response.text


def build_notice(board: Board, article: dict, html: str) -> dict:
    url = f"{board.url}?mode=view&articleNo={article['articleNo']}"
    detail = parse_detail(html, url)
    posted = date.fromisoformat(article["publishedAt"])
    start, end = read_period(article["title"], detail["content"], posted)
    return {
        "source": board.source,
        "category": category_of(article["title"], board.category),
        "url": url,
        "applyStart": start and start.isoformat(),
        "applyEnd": end and end.isoformat(),
        **article,
        **detail,
    }


async def wait_for_spring(spring: httpx.AsyncClient) -> None:
    """배포 중에는 Spring이 잠시 꺼진다. 켜질 때까지 기다렸다가 이어서 모은다."""
    while True:
        try:
            if (await spring.get("/actuator/health")).is_success:
                return
        except httpx.HTTPError:
            pass
        logger.warning("Spring이 응답하지 않아 %d초 뒤 다시 확인", SPRING_WAIT_SECONDS)
        await asyncio.sleep(SPRING_WAIT_SECONDS)


async def crawl_board(site: httpx.AsyncClient, spring: httpx.AsyncClient, board: Board, oldest: date) -> None:
    """최신 글부터 oldest에 올라온 글까지 모은다. 저장된 글은 건너뛰므로 중간에 끊겨도 다시 돌리면 이어진다."""
    response = await spring.get("/api/internal/notices/article-numbers", params={"source": board.source})
    response.raise_for_status()
    saved_article_nos = set(response.json())
    seen, saved_count, failed_count = set(), 0, 0

    for offset in itertools.count(0, PAGE_SIZE):
        page = parse_list(await fetch(site, f"{board.url}?mode=list&articleLimit={PAGE_SIZE}&article.offset={offset}"))
        # 고정글은 쪽마다 다시 나온다. 처음 보는 기간 안의 글이 없으면 끝까지 온 것이다
        unseen = {
            no: article
            for no, article in page.items()
            if no not in seen and date.fromisoformat(article["publishedAt"]) >= oldest
        }
        if not unseen:
            break
        seen.update(unseen)
        for article_no, article in unseen.items():
            if article_no in saved_article_nos:
                continue
            url = f"{board.url}?mode=view&articleNo={article_no}"
            try:
                notice = build_notice(board, article, await fetch(site, url))
            except Exception:
                failed_count += 1
                logger.exception("공지 수집 실패: %s", url)
                continue
            # 저장하지 못하면 이 게시판을 멈춘다. Spring이 꺼진 동안 학교 사이트에 헛되이 요청하지 않기 위해서다
            (await spring.put("/api/internal/notices", json=[notice])).raise_for_status()
            saved_count += 1
    logger.info("%s(%s부터): 전체 %d건, 저장 %d건, 실패 %d건", board.source, oldest, len(seen), saved_count, failed_count)


async def crawl(boards: list[Board] = BOARDS) -> None:
    boards_by_host = defaultdict(list)
    for board in boards:
        boards_by_host[urlsplit(board.url).hostname].append(board)
    async with (
        httpx.AsyncClient(headers={"User-Agent": USER_AGENT}, timeout=TIMEOUT_SECONDS) as site,
        httpx.AsyncClient(
            base_url=os.environ["SPRING_BASE_URL"],
            headers={"X-API-Key": os.environ["WORKER_API_KEY"]},
            timeout=TIMEOUT_SECONDS,
        ) as spring,
    ):

        async def crawl_host(host_boards: list[Board]) -> None:
            for oldest, board in itertools.product((date.today() - timedelta(days=RECENT_DAYS), date.min), host_boards):
                await wait_for_spring(spring)
                try:
                    await crawl_board(site, spring, board, oldest)
                except Exception:
                    logger.exception("게시판 수집 실패: %s", board.source)

        # 사이트끼리는 나란히, 한 사이트 안에서는 간격을 지키며 차례로 읽는다
        await asyncio.gather(*map(crawl_host, boards_by_host.values()))


async def reapply_rules() -> None:
    """저장된 공지에 지금 규칙을 다시 적용한다. 수집은 저장된 글을 다시 읽지 않아 규칙을 고쳐도 그대로이기 때문이다."""
    fallbacks = {board.source: board.category for board in BOARDS}
    params, changed_count = {}, 0
    async with httpx.AsyncClient(
        base_url=os.environ["SPRING_BASE_URL"],
        headers={"X-API-Key": os.environ["WORKER_API_KEY"]},
        timeout=TIMEOUT_SECONDS,
    ) as spring:
        await wait_for_spring(spring)
        while True:
            response = await spring.get("/api/internal/notices", params=params)
            response.raise_for_status()
            notices = response.json()
            if not notices:
                break
            changes = []
            for notice in notices:
                if notice["source"] not in fallbacks:
                    continue
                start, end = read_period(notice["title"], notice["content"], date.fromisoformat(notice["publishedAt"]))
                values = {
                    "category": category_of(notice["title"], fallbacks[notice["source"]]),
                    "applyStart": start and start.isoformat(),
                    "applyEnd": end and end.isoformat(),
                }
                if any(notice[key] != value for key, value in values.items()):
                    changes.append({"id": notice["id"], **values})
            if changes:
                (await spring.patch("/api/internal/notices", json=changes)).raise_for_status()
                changed_count += len(changes)
            params = {"after": notices[-1]["id"]}
    logger.info("저장된 공지에 규칙 다시 적용: %d건 바뀜", changed_count)


async def crawl_periodically() -> None:
    finished_at = None
    async with httpx.AsyncClient(base_url=os.environ["SPRING_BASE_URL"], timeout=TIMEOUT_SECONDS) as spring:
        while True:
            # Spring이 꺼진 동안에는 관리자가 끈 설정을 알 수 없으므로 켜진 뒤에 읽는다
            await wait_for_spring(spring)
            settings = await asyncio.to_thread(ai.load_settings)
            interval = int(settings.get("crawl.interval-hours", "1")) * 60 * 60
            if is_collecting(settings) and finished_at is None:
                try:
                    await reapply_rules()
                except Exception:
                    logger.exception("저장된 공지에 규칙 다시 적용 실패")
            if is_collecting(settings) and (finished_at is None or time.monotonic() - finished_at >= interval):
                try:
                    await crawl()
                except Exception:
                    logger.exception("공지 수집 실패")
                finished_at = time.monotonic()
            await asyncio.sleep(SETTINGS_POLL_SECONDS)


@asynccontextmanager
async def lifespan(_: FastAPI) -> AsyncIterator[None]:
    # 자동 수집은 설정이나 CRAWL_ENABLED로 켠다. 로컬은 python -m app.crawler로 필요한 만큼만 넣는다
    logging.basicConfig(level=logging.INFO)
    tasks = [asyncio.create_task(crawl_periodically()), asyncio.create_task(index_periodically())]
    # Claude 비용이 들어 따로 켠다
    if os.environ.get("ANALYSIS_ENABLED") == "true":
        tasks.append(asyncio.create_task(analyze_periodically()))
    yield
    for task in tasks:
        task.cancel()


if __name__ == "__main__":
    logging.basicConfig(level=logging.INFO)
    asyncio.run(crawl([board for board in BOARDS if not sys.argv[1:] or board.source in sys.argv[1:]]))
