"""수집할 사이트에 요청하고 본문을 글로 바꾼다. 학교 게시판과 외부 공모전이 함께 쓴다."""

import asyncio
import logging
from collections import defaultdict
from urllib.parse import urlsplit

import httpx
from bs4 import Tag

logger = logging.getLogger(__name__)

# 한 사이트에는 한 번에 하나씩 이 간격으로 요청한다. 본교와 대학원의 robots.txt가 정한 값이고, 정하지 않은 사이트도 똑같이 지킨다
CRAWL_DELAY_SECONDS = 10
# 공지, 교수, 대학원 수집이 같은 사이트를 동시에 읽어도 간격을 지킨다
host_locks: defaultdict[str, asyncio.Lock] = defaultdict(asyncio.Lock)
# 서버가 바쁘다고 하면 쉬었다가 한 번 더 요청한다
BUSY_STATUS_CODES = {429, 503}
BUSY_WAIT_SECONDS = 60


class LoginRequiredError(Exception):
    """학교가 로그인한 사람에게만 보여 주는 글이다."""


def extract_text(content: Tag) -> str:
    # 인라인 태그에서 문장이 끊기지 않게 블록 태그 끝에서만 줄을 바꾼다
    for block in content.select("br, p, div, li, tr, h1, h2, h3, h4, h5, h6"):
        block.append("\n")
    for cell in content.select("td, th"):
        cell.append(" ")
    lines = (" ".join(line.split()) for line in content.get_text().splitlines())
    return "\n".join(line for line in lines if line)


async def request(site: httpx.AsyncClient, url: str, form: dict | None = None) -> httpx.Response:
    """form을 주면 POST로 보낸다."""
    method = "POST" if form else "GET"
    async with host_locks[urlsplit(url).hostname]:
        await asyncio.sleep(CRAWL_DELAY_SECONDS)
        response = await site.request(method, url, data=form)
        if response.status_code in BUSY_STATUS_CODES:
            logger.warning("%d 응답이라 %d초 쉼: %s", response.status_code, BUSY_WAIT_SECONDS, url)
            await asyncio.sleep(BUSY_WAIT_SECONDS)
            response = await site.request(method, url, data=form)
    # 학교 사이트는 로그인이 필요한 글을 auty=LOGIN이 붙은 로그인 주소로 보낸다
    if response.is_redirect and "auty=LOGIN" in response.headers["location"]:
        raise LoginRequiredError(url)
    response.raise_for_status()
    return response


async def fetch(site: httpx.AsyncClient, url: str, form: dict | None = None) -> str:
    return (await request(site, url, form)).text
