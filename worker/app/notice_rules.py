"""공지의 분야와 신청 기간을 읽는 규칙. web/lib/collect/parse.mjs에서 옮겼다."""

import re
from datetime import date, timedelta

CATEGORY_RULES = [
    ("GENERAL", r"사무보조"),
    ("SCHOLARSHIP", r"장학|근로|학자금"),
    ("STARTUP", r"창업|스타트업"),
    ("CONTEST", r"(?i)공모|경진|대회|해커톤|챌린지|challenge|콘테스트|인재페스티벌"),
    ("INTERNSHIP", r"인턴|현장실습|채용|취업|공채|일경험"),
    ("EXCHANGE", r"(?i)교환학생|exchange student|해외\s*(?:\S+\s*)?(?:연수|전공연수|파견|탐방|봉사)|파견\s*학생|어학연수|단기\s*연수|방문학생|\bWEST\b|버디"),
    ("RESEARCH", r"연구원|연구생|학부연구|연구실"),
    ("CLUB", r"동아리|스터디|서포터즈|기자단|홍보대사"),
    ("ACADEMIC", r"전과|복수|부전공|재수강|졸업|휴학|복학|수강신청|계절학기|전공배정|전공 신청|등록$"),
    ("EDUCATION", r"(?i)교육|특강|TOPIK|토익|토플|자격|강좌|강의|수강생|아카데미|캠프|학습|부트캠프"),
]

# 단어는 맞아도 학생이 신청할 수 없거나 내용이 다른 글
NOT_APPLICABLE = {
    "CONTEST": r"학술\s*대회|체육\s*대회|수상|시상|결과|명단|진출|당선",
    "INTERNSHIP": r"^(?!.*인턴).*(?:교원|교수|강사|교사|입학사정관|행정실|세종대학교.*(?:직원|계약직|전문인력|매니저).*채용)",
    "EXCHANGE": r"교원|강사|결과|명단|합격",
}

DAY = r"(?:['’‘]?(20\d\d|\d\d)\s*[.년/-]\s*)?(1[0-2]|0?[1-9])\s*[.월/-]\s*(3[01]|[12]\d|0?[1-9])(?!\d)\s*[.일]?"
GAP = (
    r"(?:\s*\([^)]{1,12}\))*\s*[,.]?\s*"
    r"(?:\(?(?:오전|오후|낮|밤)?\s*\d{1,2}\s*(?:시|:\s*\d\d)\s*(?:\d{1,2}분)?\)?)?\s*(?:부터)?\s*"
)
TILDE = "[~∼〜～–-]"
KEYWORD = re.compile(
    r"(?:신청|접수|모집|지원|응모|제출|등록|참가)\s*(?:서\s*제출\s*)?(?:기간|기한|마감\s*일?|일정|일시|일자|방법|서류)?"
)
# 합격자가 먼저 지켜야 할 마감. 나중에 내는 졸업증명서의 제출기간과 헷갈리지 않게 이것만 본다
DEPOSIT_KEYWORD = re.compile(r"납\s*부\s*기\s*[간한]")
RANGE = re.compile(f"{DAY}{GAP}{TILDE}\\s*{DAY}")
SAME_MONTH_RANGE = re.compile(f"{DAY}{GAP}{TILDE}\\s*(3[01]|[12]\\d|0?[1-9])\\s*(?:일|\\()")
UNTIL = re.compile(f"(?:[~∼〜～]\\s*{DAY}|{DAY}{GAP}(?:까지|마감|한))")
ONLY_DAY = re.compile(f"^\\s*[:：]?\\s*{DAY}")
# 다른 일정이 시작되는 곳
OTHER_SCHEDULE = re.compile(r"면접|발표|행사|교육\s*기간|운영|활동\s*기간|근무|사용\s*기간|일시\s*:|대회")
ENGLISH_DEADLINE = re.compile(
    r"(?:application|registration)[^.]{0,120}?[~–-]\s*([a-z]+)\s+(\d{1,2}),?\s+(20\d\d)", re.IGNORECASE
)
MONTHS = "january february march april may june july august september october november december".split()


def category_of(title: str, fallback: str) -> str:
    category = next((category for category, pattern in CATEGORY_RULES if re.search(pattern, title)), fallback)
    excluded = NOT_APPLICABLE.get(category)
    return "GENERAL" if excluded and re.search(excluded, title) else category


def make_date(year: int, month: int, day: int) -> date | None:
    try:
        return date(year, month, day)
    except ValueError:
        return None


def read_period(title: str, body: str, posted: date) -> tuple[date | None, date | None]:
    if "합격" in title and "예치금" in body:
        return find_period(body, posted, DEPOSIT_KEYWORD)
    start, end = find_period(body, posted)
    return (start, end) if end else find_period(title, posted)


def find_period(body: str, posted: date, keywords: re.Pattern = KEYWORD) -> tuple[date | None, date | None]:
    """신청 시작일과 마감일. 틀린 날짜를 보여 주는 것보다 모른다고 하는 편이 나아서, 읽지 못하면 (None, None)이다."""

    def near(year: str | None, month: str, day: str) -> date | None:
        if year:
            return make_date(int(year) + (2000 if len(year) == 2 else 0), int(month), int(day))
        found = make_date(posted.year, int(month), int(day))
        if found and found < posted - timedelta(days=60):
            return make_date(posted.year + 1, int(month), int(day))
        return found

    def fits(end: date | None) -> bool:
        return end is not None and posted <= end <= posted + timedelta(days=240)

    body = " ".join(body.split())
    hits = []
    for keyword in keywords.finditer(body):
        part = OTHER_SCHEDULE.split(body[keyword.end() : keyword.end() + 90])[0]
        start = end = None
        if m := RANGE.search(part):
            start = near(m[1], m[2], m[3])
            next_year = str(int(m[1]) + 1) if m[1] else None
            end = near(m[4] or (m[1] if int(m[5]) >= int(m[2]) else next_year), m[5], m[6])
        elif m := SAME_MONTH_RANGE.search(part):
            start, end = near(m[1], m[2], m[3]), near(m[1], m[2], m[4])
        elif m := UNTIL.search(part):
            end = near(m[1], m[2], m[3]) if m[2] else near(m[4], m[5], m[6])
        elif re.search(r"마감\s*일?$", keyword[0]) and (m := ONLY_DAY.search(part)):
            end = near(m[1], m[2], m[3])
        if fits(end) and (start is None or start <= end):
            is_strong = re.search(r"기간|기한|마감|일정|일자", keyword[0]) is not None
            hits.append((is_strong, start, end))
    if not hits:
        return None, None
    _, start, end = next((hit for hit in hits if hit[0]), hits[0])
    # 한국어와 영어 본문의 마감이 다르면 놓치지 않게 이른 쪽을 쓴다
    if (m := ENGLISH_DEADLINE.search(body)) and m[1].lower() in MONTHS:
        english_end = make_date(int(m[3]), MONTHS.index(m[1].lower()) + 1, int(m[2]))
        if fits(english_end) and english_end < end:
            end = english_end
    return start, end
