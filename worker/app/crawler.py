"""세종대 공지 게시판과 외부 공모전을 수집해 Spring에 넘긴다. 한 번만 실행: python -m app.crawler [출처 이름 ...]"""

import asyncio
import itertools
import logging
import os
import re
import sys
from collections import defaultdict
from datetime import UTC, date, datetime, timedelta
from urllib.parse import parse_qs, urljoin, urlsplit

import httpx
from bs4 import BeautifulSoup, Tag

from app import ai, contests
from app.indexer import is_collecting
from app.notice_rules import category_of, read_period
from app.site import BUSY_STATUS_CODES, LoginRequiredError, extract_text, fetch
from app.sources import BOARDS, Board

logger = logging.getLogger(__name__)

USER_AGENT = "notice-collector/0.1"
SPRING_WAIT_SECONDS = 30
# 설정이 바뀌었는지 이 간격으로 확인한다
SETTINGS_POLL_SECONDS = 60
TIMEOUT_SECONDS = 30
PAGE_SIZE = 100
# 모든 게시판에서 이 기간의 글을 먼저 모으고, 더 오래된 글은 그다음에 채운다
RECENT_DAYS = 180
CONTENT_SELECTOR = ".b-content-box, .view_cont, .board-detail-content, .board-article-body"
GONE_STATUS_CODES = {404, 410}
# 원문을 확인하다 응답이 없거나 바쁘다는 답이 이만큼 이어지면 그 사이트는 다음 수집 때 확인한다
STALLED_LIMIT = 3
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


async def save_notice(spring: httpx.AsyncClient, notice: dict) -> None:
    """Spring이 배포로 꺼져 저장하지 못했으면 켜진 뒤 한 번 더 저장한다."""
    try:
        response = await spring.put("/api/internal/notices", json=[notice])
    except httpx.TransportError:
        response = None
    if response is None or response.is_server_error:
        logger.warning("저장하지 못해 Spring을 확인한 뒤 다시 저장: %s", notice["url"])
        await wait_for_spring(spring)
        response = await spring.put("/api/internal/notices", json=[notice])
    response.raise_for_status()


async def crawl_board(site: httpx.AsyncClient, spring: httpx.AsyncClient, board: Board, oldest: date) -> None:
    """최신 글부터 oldest에 올라온 글까지 모은다. 저장된 글은 건너뛰므로 중간에 끊겨도 다시 돌리면 이어진다."""
    response = await spring.get("/api/internal/notices/article-numbers", params={"source": board.source})
    response.raise_for_status()
    saved_article_nos = set(response.json())
    seen, saved_count, login_required_count, failed_count = set(), 0, 0, 0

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
            except LoginRequiredError:
                login_required_count += 1
                continue
            except Exception:
                failed_count += 1
                logger.exception("공지 수집 실패: %s", url)
                continue
            # 다시 저장해도 안 되면 이 게시판을 멈춘다. 저장하지 못할 글을 학교 사이트에 헛되이 요청하지 않기 위해서다
            await save_notice(spring, notice)
            saved_count += 1
    logger.info(
        "%s(%s부터): 전체 %d건, 저장 %d건, 로그인 필요 %d건, 실패 %d건",
        board.source, oldest, len(seen), saved_count, login_required_count, failed_count,
    )


async def is_gone(site: httpx.AsyncClient, url: str) -> bool:
    """지워졌다고 답할 때만 True다. 글을 읽지 못하면 있는지 알 수 없으므로 예외를 낸다."""
    try:
        parse_detail(await fetch(site, url), url)
    except httpx.HTTPStatusError as error:
        if error.response.status_code in GONE_STATUS_CODES:
            return True
        raise
    return False


async def check_sources(site: httpx.AsyncClient, spring: httpx.AsyncClient, notices: list[dict]) -> None:
    """한 사이트의 신청 중인 공지가 원문에 아직 있는지 확인한다. 저장된 글은 다시 읽지 않아 지워져도 모르기 때문이다."""
    results, missing_by_board = [], defaultdict(list)
    stalled_count = failed_count = 0
    for notice in notices:
        try:
            if await is_gone(site, notice["url"]):
                missing_by_board[notice["url"].split("?")[0]].append(notice)
            else:
                results.append({"id": notice["id"], "gone": False})
            stalled_count = 0
        except LoginRequiredError:
            stalled_count = 0
        except Exception as error:
            failed_count += 1
            logger.warning("원문 확인 실패: %s %r", notice["url"], error)
            busy = isinstance(error, httpx.HTTPStatusError) and error.response.status_code in BUSY_STATUS_CODES
            stalled_count = stalled_count + 1 if busy or isinstance(error, httpx.TransportError) else 0
            if stalled_count == STALLED_LIMIT:
                logger.warning("사이트가 응답하지 않아 원문 확인을 멈춤: %s", notice["url"])
                break
    # 사이트가 고장 나 모든 주소에 404를 줄 수 있다. 같은 게시판의 목록이 열린 뒤에도 404인 글만 지워진 것으로 본다
    for board_url, missing in missing_by_board.items():
        try:
            if not parse_list(await fetch(site, f"{board_url}?mode=list")):
                continue
            for notice in missing:
                if await is_gone(site, notice["url"]):
                    results.append({"id": notice["id"], "gone": True})
        except Exception as error:
            logger.warning("다시 확인하지 못해 사라졌는지 정하지 않음: %s %r", board_url, error)
    (await spring.put("/api/internal/notices/source-checks", json=results)).raise_for_status()
    logger.info(
        "%s 원문 확인: %d건 중 사라짐 %d건, 실패 %d건",
        urlsplit(notices[0]["url"]).hostname, len(notices), sum(result["gone"] for result in results), failed_count,
    )


async def crawl(sources: list[str] | None = None) -> None:
    """sources를 주면 그 출처만, 없으면 모두 모은다."""
    boards_by_host = defaultdict(list)
    for board in BOARDS:
        if not sources or board.source in sources:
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

        async def crawl_contest_site(source: str) -> None:
            await wait_for_spring(spring)
            try:
                await contests.crawl(site, spring, source, save_notice)
            except Exception:
                logger.exception("공모전 수집 실패: %s", source)

        # 사이트끼리는 나란히, 한 사이트 안에서는 간격을 지키며 차례로 읽는다
        await asyncio.gather(
            *map(crawl_host, boards_by_host.values()),
            *(crawl_contest_site(source) for source in contests.SITES if not sources or source in sources),
        )
        if sources:
            return

        async def check_host(notices: list[dict]) -> None:
            try:
                await check_sources(site, spring, notices)
            except Exception:
                logger.exception("원문 확인 실패: %s", notices[0]["url"])

        # 같은 사이트에 겹쳐 요청하지 않게 게시판을 모두 읽은 뒤에 한다
        await wait_for_spring(spring)
        try:
            response = await spring.get("/api/internal/notices/source-checks")
            response.raise_for_status()
        except httpx.HTTPError:
            logger.exception("원문을 확인할 공지를 받지 못함")
            return
        notices_by_host = defaultdict(list)
        for notice in response.json():
            notices_by_host[urlsplit(notice["url"]).hostname].append(notice)
        await asyncio.gather(*map(check_host, notices_by_host.values()))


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


async def is_due(spring: httpx.AsyncClient, interval: timedelta) -> bool:
    """마지막 수집 시각은 Spring이 안다. 워커를 다시 배포할 때마다 새로 모으지 않기 위해서다."""
    response = await spring.get("/api/internal/crawl-runs/latest")
    response.raise_for_status()
    finished_at = response.json()["finishedAt"]
    return finished_at is None or datetime.now(UTC) - datetime.fromisoformat(finished_at) >= interval


async def crawl_periodically() -> None:
    rules_applied = False
    async with httpx.AsyncClient(
        base_url=os.environ["SPRING_BASE_URL"],
        headers={"X-API-Key": os.environ["WORKER_API_KEY"]},
        timeout=TIMEOUT_SECONDS,
    ) as spring:
        while True:
            # Spring이 꺼진 동안에는 관리자가 끈 설정을 알 수 없으므로 켜진 뒤에 읽는다
            await wait_for_spring(spring)
            settings = await asyncio.to_thread(ai.load_settings)
            interval = timedelta(hours=int(settings.get("crawl.interval-hours", "1")))
            if is_collecting(settings) and not rules_applied:
                try:
                    await reapply_rules()
                except Exception:
                    logger.exception("저장된 공지에 규칙 다시 적용 실패")
                rules_applied = True
            try:
                if is_collecting(settings) and await is_due(spring, interval):
                    await crawl()
                    (await spring.post("/api/internal/crawl-runs")).raise_for_status()
            except Exception:
                logger.exception("공지 수집 실패")
            await asyncio.sleep(SETTINGS_POLL_SECONDS)


if __name__ == "__main__":
    logging.basicConfig(level=logging.INFO)
    asyncio.run(crawl(sys.argv[1:]))
