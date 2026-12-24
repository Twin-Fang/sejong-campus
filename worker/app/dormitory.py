"""행복기숙사 공지의 목록과 본문을 읽는다. 화면이 부르는 주소에 그대로 요청하고 JSON을 받는다."""

import json
from datetime import date
from html import unescape
from urllib.parse import urlencode

import httpx
from bs4 import BeautifulSoup

from app.notice_rules import category_of, read_period
from app.site import extract_text, fetch

SOURCE = "행복기숙사"
# 제목으로 분야를 가르지 못했을 때 쓰는 값
CATEGORY = "GENERAL"
BBS = "https://happydorm.sejong.ac.kr/bbs"
BOARD = {"bbs_locgbn": "SJ", "bbs_id": "notice"}
MAX_ATTACHMENTS = 5


async def read_page(site: httpx.AsyncClient, offset: int, size: int) -> dict[str, dict]:
    form = {"cPage": offset // size + 1, "rows": size, **BOARD, "sType": "", "sWord": ""}
    page = json.loads(await fetch(site, f"{BBS}/getBbsList.do", form))["root"][0]
    # 고정글은 쪽마다 다시 나온다
    articles = {
        str(row["seq"]): {"articleNo": str(row["seq"]), "publishedAt": row["regdate"]} for row in page["topList"] + page["list"]
    }
    if not articles:
        raise ValueError("목록에서 게시글을 찾지 못했습니다")
    return articles


async def read_notice(site: httpx.AsyncClient, article: dict) -> dict:
    query = {"seq": article["articleNo"], **BOARD}
    found = json.loads(await fetch(site, f"{BBS}/getBbsView.do", query))["root"]
    if not found:
        raise ValueError("본문을 찾지 못했습니다")
    detail = found[0]
    # 목록의 제목은 길면 잘려 있어 본문과 함께 온 제목을 쓴다. 작성자는 직원 이름일 수 있어 저장하지 않는다
    title = unescape(detail["subject"].replace('\\"', '"')).strip()
    # 본문에는 따옴표와 줄바꿈이 \" 와 \n 글자로 들어 있다
    html = detail.get("contents", "").replace('\\"', '"').replace("\\n", "")
    content = extract_text(BeautifulSoup(html, "html.parser"))
    start, end = read_period(title, content, date.fromisoformat(article["publishedAt"]))
    return {
        "source": SOURCE,
        "category": category_of(title, CATEGORY),
        "title": title,
        "department": "",
        "content": content,
        "applyStart": start and start.isoformat(),
        "applyEnd": end and end.isoformat(),
        "url": f"{BBS}/getBbsWriteView.do?{urlencode(query)}",
        "attachments": [
            {"name": detail[f"file_name{no}"], "url": f"{BBS}/file_Download.do?{urlencode({'fileseq': no, **query})}"}
            for no in range(1, MAX_ATTACHMENTS + 1)
            if detail.get(f"file_name{no}")
        ],
        **article,
    }
