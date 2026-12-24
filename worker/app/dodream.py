"""두드림의 비교과 프로그램을 모아 Spring에 넘긴다.

robots.txt가 첫 화면만 허용한다. 프로그램 상세, 전체 목록, 일정 API는 학교의 허락이 없어 요청하지 않는다.
"""

import logging
from collections import defaultdict
from collections.abc import Awaitable, Callable
from datetime import datetime

import httpx
from bs4 import BeautifulSoup, Tag

from app.site import fetch

logger = logging.getLogger(__name__)

SOURCE = "두드림"
FRONT_PAGE = "https://do.sejong.ac.kr/"


def read_text(item: Tag, selector: str) -> str:
    found = item.select_one(selector)
    return " ".join(found.get_text().split()) if found else ""


def read_periods(item: Tag) -> dict[str, tuple[datetime, datetime]]:
    """'신청'과 '운영' 기간."""
    periods = {}
    for layer in item.select(".date_layer"):
        times = [datetime.fromisoformat(time["datetime"]) for time in layer.select("time[datetime]")]
        if len(times) == 2:
            periods[read_text(layer, ".date_title").rstrip(":")] = (times[0], times[1])
    return periods


def format_period(period: tuple[datetime, datetime]) -> str:
    return " ~ ".join(f"{time:%Y.%m.%d %H:%M}" for time in period)


def describe_topic(name: str, item: Tag, periods: dict[str, tuple[datetime, datetime]]) -> str:
    details = [f"{label} 기간: {format_period(period)}" for label, period in periods.items()]
    # 신청한 사람 수는 날마다 바뀌어 넣지 않는다. 넣으면 매번 바뀐 글로 저장돼 다시 분석하고 임베딩한다
    if capacity := read_text(item, ".bottom label").partition("/")[2]:
        details.append(f"정원: {capacity}")
    if participation := read_text(item, ".info_signin .type"):
        details.append(f"참여 방식: {participation}")
    point = item.select_one(".point")
    if point and (mileage := point.next_sibling.strip()):
        details.append(f"마일리지: {mileage}")
    return "\n".join([name, *(f"- {detail}" for detail in details)])


def parse_program(article_no: str, items: list[Tag]) -> dict | None:
    """한 프로그램이 주제마다 되풀이되므로 하나로 합친다. 신청 기간이 없으면 None이다."""
    topics, apply_periods = {}, []
    for item in items:
        periods = read_periods(item)
        if "신청" not in periods:
            continue
        apply_periods.append(periods["신청"])
        # 주제 칸이 비어 있으면 제목 자리에 주제 이름이 있다
        name = read_text(item, ".topic span") or read_text(item, ".title_wrap .title")
        topics[name] = describe_topic(name, item, periods)
    if not topics:
        return None
    start, end = min(start for start, _ in apply_periods), max(end for _, end in apply_periods)
    titled = next((item for item in items if read_text(item, ".topic span")), items[0])
    organizer = f"{read_text(titled, '.institution')} {read_text(titled, 'span.department')}".strip()
    return {
        "source": SOURCE,
        "articleNo": article_no,
        "category": "EXTRACURRICULAR",
        "title": read_text(titled, ".title_wrap .title"),
        "department": organizer,
        # 첫 화면의 순서는 날마다 바뀌므로 이름순으로 적어 같은 내용이면 같은 본문이 되게 한다
        "content": "\n".join(
            [f"주관: {organizer}", f"전체 신청 기간: {format_period((start, end))}", *(topics[name] for name in sorted(topics))]
        ),
        # 올린 날을 알려 주지 않아 신청 시작일을 쓴다. 수집한 날로 두면 날마다 바뀌어 다시 저장된다
        "publishedAt": start.date().isoformat(),
        "applyStart": start.date().isoformat(),
        "applyEnd": end.date().isoformat(),
        "url": f"{FRONT_PAGE}ko/program/all/view/{article_no}",
        "attachments": [],
    }


async def crawl(
    site: httpx.AsyncClient, spring: httpx.AsyncClient, save_notice: Callable[[httpx.AsyncClient, dict], Awaitable[None]]
) -> None:
    """신청 기간이 늘거나 주제가 추가될 수 있어 저장한 프로그램도 다시 넘긴다. 바뀐 게 없으면 Spring이 글을 고치지 않는다."""
    items_by_program = defaultdict(list)
    for item in BeautifulSoup(await fetch(site, FRONT_PAGE), "html.parser").select("[data-role=item]"):
        items_by_program[item.select_one("a[data-idx]")["data-idx"]].append(item)
    if not items_by_program:
        raise ValueError("첫 화면에서 프로그램을 찾지 못했습니다")
    saved_count = 0
    for article_no, items in items_by_program.items():
        program = parse_program(article_no, items)
        if program is None:
            logger.warning("신청 기간을 찾지 못한 프로그램: %s", article_no)
            continue
        await save_notice(spring, program)
        saved_count += 1
    logger.info("%s: 확인 %d건, Spring에 넘김 %d건", SOURCE, len(items_by_program), saved_count)
