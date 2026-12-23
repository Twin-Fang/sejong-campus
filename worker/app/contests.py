"""링커리어와 데이콘에서 모집 중인 공모전과 대외활동을 모아 Spring에 넘긴다."""

import itertools
import json
import logging
import re
from collections.abc import AsyncIterator, Awaitable, Callable
from datetime import date, datetime
from zoneinfo import ZoneInfo

import httpx
from bs4 import BeautifulSoup

from app.site import extract_text, fetch

logger = logging.getLogger(__name__)

SEOUL = ZoneInfo("Asia/Seoul")
LINKAREER = "https://linkareer.com"
# 링커리어 목록과 거기서 모을 종류. 대외활동 목록에는 교육 광고(6)가 섞여 나온다
LINKAREER_TYPES = {"contest": 3, "activity": 1}
DACON = "https://dacon.io"
DACON_CLOSED = re.compile("마감|연습")
DACON_APPLY_END = re.compile(r"(\d\d)\.(\d\d)\s*참가\s*신청\s*마감")


def read_next_data(html: str) -> dict:
    script = BeautifulSoup(html, "html.parser").select_one("script#__NEXT_DATA__")
    if script is None:
        raise ValueError("링커리어 데이터를 찾지 못했습니다")
    return json.loads(script.string)["props"]["pageProps"]


def to_date(milliseconds: int | None) -> date | None:
    return datetime.fromtimestamp(milliseconds / 1000, SEOUL).date() if milliseconds else None


async def list_linkareer(site: httpx.AsyncClient) -> AsyncIterator[tuple[str, str]]:
    """모집 중인 공모전과 대외활동의 번호와 주소. 목록은 기본으로 모집 중인 것만 최신순으로 준다."""
    for name, type_id in LINKAREER_TYPES.items():
        for page in itertools.count(1):
            data = read_next_data(await fetch(site, f"{LINKAREER}/list/{name}?page={page}"))
            items = data["activityItems"]
            if not items and page == 1:
                raise ValueError(f"목록에서 글을 찾지 못했습니다: {name}")
            if not items:
                break
            for item in items:
                article_no = item["url"].rsplit("/", 1)[1]
                if data["__APOLLO_STATE__"][f"Activity:{article_no}"]["activityTypeID"] == type_id:
                    yield article_no, item["url"]


def parse_linkareer(html: str, article_no: str) -> dict:
    state = read_next_data(html)["__APOLLO_STATE__"]
    activity = state[f"Activity:{article_no}"]

    def names(field: str) -> str:
        # 다른 곳을 가리키는 값과 바로 들어 있는 값이 섞여 있다
        values = (state[item["__ref"]] if "__ref" in item else item for item in activity[field] or [])
        return ", ".join(value["name"] for value in values)

    text = extract_text(BeautifulSoup(state[activity["detailText"]["__ref"]]["text"], "html.parser"))
    start = to_date(activity["recruitStartAt"])
    # 채워지면 마감하는 공모전(ASAP)에는 임시 날짜가 들어 있어 마감일을 비운다
    end = None if activity["recruitType"] == "ASAP" else to_date(activity["recruitCloseAt"])
    if activity["activityTypeID"] == LINKAREER_TYPES["contest"]:
        category, summary = "CONTEST", f"공모 분야: {names('categories')}"
    else:
        category, summary = "ACTIVITY", f"활동 분야: {names('categories')}\n관심 분야: {names('interests')}\n지역: {names('regions')}"
    return {
        "category": category,
        "title": activity["title"].strip(),
        "department": activity["organizationName"] or "",
        "content": f"{summary}\n참가 대상: {names('targets')}\n{text}",
        "publishedAt": to_date(activity["createdAt"]).isoformat(),
        "applyStart": start and start.isoformat(),
        "applyEnd": end and end.isoformat(),
    }


async def list_dacon(site: httpx.AsyncClient) -> AsyncIterator[tuple[str, str]]:
    """모집 중인 대회의 번호와 주소. 목록에는 끝난 대회와 연습용 대회도 섞여 있다."""
    cards = BeautifulSoup(await fetch(site, f"{DACON}/competitions"), "html.parser").select("div.comp")
    if not cards:
        raise ValueError("목록에서 대회를 찾지 못했습니다")
    for card in cards:
        link = card.select_one("a[href*='/competitions/official/']")
        if link and not DACON_CLOSED.search(card.select_one(".dday").get_text()):
            article_no = re.search(r"/official/(\d+)", link["href"])[1]
            yield article_no, f"{DACON}/competitions/official/{article_no}/overview/description"


def parse_dacon(html: str, article_no: str) -> dict:
    soup = BeautifulSoup(html, "html.parser")
    start, end = (
        date.fromisoformat(re.search(rf'{field}:"(\d{{4}}-\d\d-\d\d)', html)[1]) for field in ("period_start", "period_end")
    )
    # 일정에는 연도가 없다. 신청은 대회가 끝나기 전에 마감되므로 종료일에서 연도를 정한다
    schedule = " ".join(soup.select_one(".timeline").get_text(" ").split())
    if m := DACON_APPLY_END.search(schedule):
        month, day = int(m[1]), int(m[2])
        end = date(end.year - ((month, day) > (end.month, end.day)), month, day)
    content = extract_text(soup.select_one(".description .ql-editor"))
    host = re.search(r"주최\s*:\s*(.+)", content)
    return {
        "category": "CONTEST",
        "title": soup.title.get_text().removesuffix(" - DACON").strip(),
        "department": host[1].strip() if host else "데이콘",
        "content": f"{content}\n대회 일정: {schedule}",
        # 올린 날을 알려 주지 않아 대회 시작일을 쓴다. 시작 전이면 오늘로 둔다
        "publishedAt": min(start, datetime.now(SEOUL).date()).isoformat(),
        # 신청을 언제 받기 시작했는지 모르고, 목록에서 신청 중인 것만 골랐다
        "applyStart": None,
        "applyEnd": end.isoformat(),
    }


# 출처 이름은 Spring의 ExternalSources와 같아야 한다
SITES: dict[str, tuple[Callable[[httpx.AsyncClient], AsyncIterator[tuple[str, str]]], Callable[[str, str], dict]]] = {
    "링커리어": (list_linkareer, parse_linkareer),
    "데이콘": (list_dacon, parse_dacon),
}


async def crawl(
    site: httpx.AsyncClient,
    spring: httpx.AsyncClient,
    source: str,
    save_notice: Callable[[httpx.AsyncClient, dict], Awaitable[None]],
) -> None:
    """저장된 글은 건너뛰므로 중간에 끊겨도 다시 돌리면 이어진다."""
    list_contests, parse = SITES[source]
    response = await spring.get("/api/internal/notices/article-numbers", params={"source": source})
    response.raise_for_status()
    # 읽는 동안 새 글이 올라오면 앞쪽 글이 다음 쪽에 다시 나온다. 모은 글도 여기에 더해 건너뛴다
    seen = set(response.json())
    skipped_count = saved_count = failed_count = 0
    async for article_no, url in list_contests(site):
        if article_no in seen:
            skipped_count += 1
            continue
        seen.add(article_no)
        try:
            contest = parse(await fetch(site, url), article_no)
        except Exception:
            failed_count += 1
            logger.exception("외부 글 수집 실패: %s", url)
            continue
        notice = {"source": source, "articleNo": article_no, "url": url, "attachments": [], **contest}
        await save_notice(spring, notice)
        saved_count += 1
    logger.info("%s: 저장 %d건, 건너뜀 %d건, 실패 %d건", source, saved_count, skipped_count, failed_count)
