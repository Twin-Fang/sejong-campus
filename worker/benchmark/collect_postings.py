"""추천 벤치마크에 쓸 실제 모집 글을 모은다. worker 폴더에서 실행한다.

uv run python -m benchmark.collect_postings

남의 글이라 저장소에 넣지 않고 benchmark/results/postings.json에 둔다. 전공마다 제목이 가까운 글과 다른 글을 섞어 20건씩 준다.
"""

import asyncio
import json
import random
from datetime import date
from pathlib import Path

import httpx

from app.contests import parse_linkareer
from app.crawler import USER_AGENT
from app.site import fetch

OUTPUT = Path(__file__).parent / "results" / "postings.json"
NOTICES = "https://api.sejong-campus.chuseok22.com/api/notices"
KINDS = {"CONTEST": "공모전·해커톤", "ACTIVITY": "대외활동·서포터즈·봉사"}
# 전공마다 가까운 글과 아무 글을 뽑아 종류별로 한 묶음을 만들고, 거기서 20건씩 준다
CLOSE, OTHERS, CANDIDATES, SUMMARY_LENGTH = 3, 6, 20, 500
# 앞의 넷은 지침을 고칠 때, 뒤의 넷은 마지막 확인에만 쓴다
STUDENTS = [
    ("컴퓨터공학과", "백엔드 개발자", "AI|개발|SW|소프트웨어|데이터|해커톤|IT|코딩|클라우드"),
    ("경영학부", "", "마케팅|경영|창업|비즈니스|브랜드|금융|기획"),
    ("국어국문학과", "출판 편집자", "출판|문학|글|수기|독서|책|기자|에세이"),
    ("호텔관광외식경영학부 호텔관광경영학전공", "호텔리어", "관광|여행|호텔|축제|외식|요리|서비스"),
    ("창의소프트학부 디자인이노베이션전공", "UX 디자이너", "디자인|포스터|UX|브랜드|일러스트|웹툰|굿즈"),
    ("생명시스템학부 식품생명공학전공", "", "식품|바이오|건강|환경|요리|뷰티|병원"),
    ("행정학과", "공무원", "정책|시민|청년|국민|행정|의회|자문"),
    ("수학통계학과", "데이터 분석가", "데이터|통계|AI|금융|분석|수학"),
]


async def list_titles(client: httpx.AsyncClient, kind: str) -> list[dict]:
    rows, page, total = [], 0, 1
    while page < total:
        data = (await client.get(NOTICES, params={"category": kind, "size": 100, "page": page})).json()
        rows += [row for row in data["content"] if row["source"] == "링커리어" and (row["applyEnd"] or "9") >= date.today().isoformat()]
        total, page = data["page"]["totalPages"], page + 1
    return rows


async def main() -> None:
    picker = random.Random(755)
    async with httpx.AsyncClient(headers={"User-Agent": USER_AGENT}, timeout=30) as client:
        titles = {kind: await list_titles(client, kind) for kind in KINDS}
        cases = []
        for kind, rows in titles.items():
            close = {}
            for major, _, words in STUDENTS:
                found = [row["url"] for row in rows if any(word in row["title"] for word in words.split("|"))]
                close[major] = picker.sample(found, min(CLOSE, len(found)))
            pool = {url for urls in close.values() for url in urls}
            pool |= set(picker.sample([row["url"] for row in rows if row["url"] not in pool], OTHERS))
            for major, goal, _ in STUDENTS:
                rest = sorted(pool - set(close[major]))
                urls = close[major] + picker.sample(rest, min(CANDIDATES - len(close[major]), len(rest)))
                picker.shuffle(urls)
                cases.append({"major": major, "goal": goal, "kind": KINDS[kind], "urls": urls})
        documents = {}
        urls = sorted({url for case in cases for url in case["urls"]})
        print(len(urls), "건을 받아요", flush=True)
        for url in urls:
            try:
                post = parse_linkareer(await fetch(client, url), url.rsplit("/", 1)[1])
            except (httpx.HTTPError, ValueError, KeyError, TypeError) as error:
                print("건너뜀", url, type(error).__name__, flush=True)
                continue
            # ExternalRecommendService.toDocument와 같은 모양이다
            documents[url] = f"제목: {post['title']}\n주최: {post['department']}\n{post['content'][:SUMMARY_LENGTH]}"
    for case in cases:
        case["documents"] = [documents[url] for url in case.pop("urls") if url in documents]
    OUTPUT.parent.mkdir(exist_ok=True)
    OUTPUT.write_text(json.dumps(cases, ensure_ascii=False, indent=1), encoding="utf-8")
    print("저장:", OUTPUT, [len(case["documents"]) for case in cases])


if __name__ == "__main__":
    asyncio.run(main())
