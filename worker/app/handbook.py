"""수강편람 PDF를 챗봇이 찾을 조각으로 바꿔 handbook.json에 저장한다.

본교 robots.txt가 첨부 파일의 자동 내려받기를 막아, 학기마다 사람이 받은 PDF로 한 번 실행한다:
python -m app.handbook <PDF 경로> <학사공지 주소>
"""

import json
import re
import sys
from collections import defaultdict
from pathlib import Path
from urllib.parse import quote

from pypdf import PdfReader

from app.indexer import split

HANDBOOK_PATH = Path(__file__).with_name("handbook.json")
# 표지와 차례
FRONT_PAGES = 2
PAGE_NUMBER = re.compile(r"^- \d+ -\n")
YEAR_HEADING = re.compile(r"^❚ (20\d\d학년도 입학자) 교과과정", re.MULTILINE)
CREDIT_TABLE = re.compile(r"^\d\. 단일전공 이수 시 학과별 졸업 이수학점.*\n", re.MULTILINE)
# 표의 한 줄: 학과 이름과 숫자들. 한 줄에 두 학과가 있기도 하고 앞에 단과대학 이름이 붙기도 한다
CREDIT_ROW = re.compile(r"([가-힣A-Z][가-힣A-Za-z ]*?)((?: \d+){6,9})(?= |$)", re.MULTILINE)
COLLEGE = re.compile(r"^\S+대학 (?=\S)")
# 표의 칸은 입학년도에 따라 다르고 숫자 개수로 가릴 수 있다
CREDIT_COLUMNS = {
    9: ["공통교양필수", "균형교양필수", "학문기초교양필수", "전공기초", "전공필수", "전공선택", "전공필수와 전공선택 합계", "전공영역 총계", "졸업학점"],
    7: ["공통교양필수", "균형교양필수", "학문기초교양필수", "전공학점 합계", "전공필수", "전공선택", "졸업학점"],
    6: ["교양필수", "학문기초교양", "전공학점 합계", "전공필수", "전공선택", "졸업학점"],
}
YEARS_PER_CHUNK = 4
SECTION_AFTER_YEARS = "자유전공학부 교과과정 안내"


def read_credits(text: str, entry_year: str) -> dict[str, str]:
    """학과별 졸업 이수학점. 숫자만 늘어선 표는 뜻으로 찾기 어려워 칸 이름을 붙여 푼다."""
    credits = {}
    for row in CREDIT_ROW.finditer(text):
        numbers = [int(number) for number in row[2].split()]
        columns = dict(zip(CREDIT_COLUMNS.get(len(numbers), []), numbers, strict=True))
        major = columns.get("전공필수와 전공선택 합계", columns.get("전공학점 합계"))
        # 칸을 잘못 읽어 틀린 학점을 알리지 않게 합계가 맞는지 확인한다
        if major != columns["전공필수"] + columns["전공선택"]:
            raise ValueError(f"표를 잘못 읽었습니다: {entry_year} {row[0]}")
        details = ", ".join(f"{name} {number}학점" for name, number in columns.items())
        credits[COLLEGE.sub("", row[1].strip())] = f"{entry_year}: {details}"
    return credits


def read_pages(pdf_path: Path, url: str) -> list[dict]:
    pages, entry_year = [], ""
    credits: defaultdict[str, list[str]] = defaultdict(list)
    # 파일 이름의 "2026-2학기 수강편람_20260812.pdf"에서 날짜를 뺀다
    name = pdf_path.stem.split("_")[0]
    for number, page in enumerate(PdfReader(pdf_path).pages, start=1):
        text = PAGE_NUMBER.sub("", page.extract_text().strip())
        if number <= FRONT_PAGES or not text:
            continue
        if heading := YEAR_HEADING.search(text):
            entry_year = heading[1]
        elif SECTION_AFTER_YEARS in text:
            entry_year = ""
        title = " ".join(filter(None, [name, entry_year, f"{number}쪽"]))
        if CREDIT_TABLE.search(text):
            for major, line in read_credits(text, entry_year).items():
                credits[major].append(line)
            continue
        # 본문에도 입학년도를 적어야 답을 만드는 모델이 다른 해의 표와 섞지 않는다
        chunks = [f"[{entry_year}]\n{piece}" if entry_year else piece for piece in split(title, text)]
        pages.append({"url": f"{url}#page={number}", "title": f"{title} | 세종대학교", "chunks": chunks})
    for major, lines in credits.items():
        title = f"{major} 졸업학점(단일전공, 입학년도별) | {name}"
        # 조각이 나뉘어도 어느 학과인지 알 수 있게 학과 이름을 다시 적는다
        chunks = [f"{major} 졸업 이수학점\n" + "\n".join(lines[start : start + YEARS_PER_CHUNK])
                  for start in range(0, len(lines), YEARS_PER_CHUNK)]
        pages.append({"url": f"{url}#major={quote(major)}", "title": title, "chunks": chunks})
    return pages


def load_pages() -> list[dict]:
    return json.loads(HANDBOOK_PATH.read_text(encoding="utf-8"))


if __name__ == "__main__":
    handbook = read_pages(Path(sys.argv[1]), sys.argv[2])
    HANDBOOK_PATH.write_text(json.dumps(handbook, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
