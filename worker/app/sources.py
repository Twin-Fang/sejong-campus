"""수집할 게시판. web/lib/collect/sources.mjs와 이슈 #31의 목록에서 옮겼다.

모두 로그인 없이 열리고 robots.txt가 허용하며, 목록과 본문이 읽히는 것을 확인했다(2026-12-23).
"""

from dataclasses import dataclass

WWW = "https://www.sejong.ac.kr"
DEPT = "https://dept.sejong.ac.kr"


@dataclass(frozen=True)
class Board:
    source: str
    url: str
    # 제목으로 분야를 가르지 못했을 때 쓰는 값
    category: str


DEPARTMENTS = {
    "admdpt": "행정학과",
    "aerodpt": "우주항공시스템공학부 우주항공공학전공",
    "aerosysdpt": "우주항공시스템공학부 항공시스템공학전공",
    "aidsdpt": "인공지능데이터사이언스학과",
    "aiitdpt": "지능정보융합학과",
    "aixee": "AI융합전자공학과",
    "anidpt": "창의소프트학부 만화애니메이션텍전공",
    "appmath": "수학통계학과",
    "archeng": "건축공학과",
    "architecture": "건축학과",
    "bioeng": "생명시스템학부 바이오산업자원공학전공",
    "builddpt": "건설환경공학과",
    "cddpt": "사이버국방학과",
    "cedpt": "컴퓨터공학과",
    "chemdpt": "화학과",
    "cndpt": "국제학부 중국통상학전공",
    "cookdpt": "호텔관광외식경영학부 외식경영학전공",
    "dairedpt": "국방AI로봇융합공학과",
    "dancedpt": "무용과",
    "dsedpt": "국방AI융합시스템공학과",
    "earthdpt": "환경융합공학과",
    "edudpt": "교육학과",
    "energydpt": "에너지자원공학과",
    "engdpt": "국제학부 영어데이터융합전공",
    "entdpt": "경제학과",
    "fasdpt": "패션디자인학과",
    "fmdpt": "호텔외식관광프랜차이즈경영학과",
    "fooddpt": "생명시스템학부 식품생명공학전공",
    "gcmdpt": "조리서비스경영학과",
    "histdpt": "역사학과",
    "hoteldpt": "호텔관광외식경영학부 호텔관광경영학전공",
    "hrbdpt": "호텔외식비즈니스학과",
    "iadpt": "글로벌인재학부 국제협력전공",
    "ibb": "생명시스템학부 바이오융합공학전공",
    "iddpt": "창의소프트학부 디자인이노베이션전공",
    "idronedpt": "우주항공시스템공학부 지능형드론융합전공",
    "intdpt": "글로벌인재학부 국제통상전공",
    "inteliotdpt": "지능IoT학과",
    "isdpt": "정보보호학과",
    "jpndpt": "국제학부 국제일본학전공",
    "kordpt": "국어국문학과",
    "korlnc": "국제인문사회학부 한국언어문화교육전공",
    "law": "법학과",
    "mediacomm": "미디어커뮤니케이션학과",
    "medpt": "기계공학과",
    "mnadpt": "경영학부",
    "musicdpt": "음악과",
    "nanodpt": "나노신소재공학과",
    "physicsastronomy": "물리천문학과",
    "picdpt": "회화과",
    "qisedpt": "양자지능정보학과",
    "qnuedpt": "양자원자력공학과",
    "smartbiol": "스마트생명산업융합학과",
    "softwaredpt": "콘텐츠소프트웨어학과",
    "soime": "AI로봇학과",
}

BOARDS = [
    Board("일반공지", f"{WWW}/kor/intro/notice1.do", "GENERAL"),
    Board("학사공지", f"{WWW}/kor/intro/notice3.do", "ACADEMIC"),
    Board("국제교류", f"{WWW}/kor/intro/notice4.do", "GENERAL"),
    Board("취업", f"{WWW}/kor/intro/notice6.do", "INTERNSHIP"),
    Board("장학", f"{WWW}/kor/intro/notice7.do", "SCHOLARSHIP"),
    Board("채용/모집", f"{WWW}/kor/intro/notice8.do", "GENERAL"),
    Board("SW중심대학", "https://sw.sejong.ac.kr/sw/notice.do", "EDUCATION"),
    Board("대양휴머니티칼리지", "https://classic.sejong.ac.kr/classic/board/notice.do", "EDUCATION"),
    Board("자유전공학부", "https://classic.sejong.ac.kr/classic/liberal/notice.do", "GENERAL"),
    Board("SHP", "https://classic.sejong.ac.kr/classic/shp/shp-notice.do", "GENERAL"),
    *(Board(name, f"{DEPT}/{slug}/board/notice.do", "GENERAL") for slug, name in DEPARTMENTS.items()),
    Board("인공지능데이터사이언스학과 학부", f"{DEPT}/aidsdpt/board/undergraduate-notice.do", "GENERAL"),
    Board("반도체시스템공학과", f"{DEPT}/ssedpt/intro/undergraduate-notice.do", "GENERAL"),
    Board("호텔관광대학", f"{DEPT}/hotelclg/intro/department-notice.do", "GENERAL"),
    Board("인문과학대학", f"{DEPT}/libarts/intro/college-events.do", "GENERAL"),
    Board("자연과학대학", f"{DEPT}/nsclg/board/notice.do", "GENERAL"),
    Board("경영경제대학", f"{DEPT}/gaclg/board/notice.do", "GENERAL"),
    Board("체육학과 취업", f"{DEPT}/pedpt/board/job-information.do", "INTERNSHIP"),
    Board("신문방송국", f"{DEPT}/newspaper_broadcasting/intro/notice.do", "CLUB"),
    Board("학생생활상담소", f"{DEPT}/scc/board/notice.do", "GENERAL"),
    Board("인권센터", f"{DEPT}/humanrights/board/notice.do", "GENERAL"),
    Board("학군단", f"{DEPT}/162rt/board/notice.do", "GENERAL"),
    Board("글로벌미디어SW센터", f"{DEPT}/gmcenter/board/notice.do", "EDUCATION"),
    Board("인문IT융합연구원", f"{DEPT}/ihit/board/notice.do", "RESEARCH"),
    Board("세종어학원", "https://ili.sejong.ac.kr/ili/community/notice.do", "EDUCATION"),
    Board("미래교육원", "https://cec.sejong.ac.kr/cec/dgr/notice.do", "EDUCATION"),
    Board("산학협력단", "https://rnd.sejong.ac.kr/rnd/community/announcement.do", "RESEARCH"),
    Board("박물관", "https://museum.sejong.ac.kr/museum/board/notice.do", "GENERAL"),
    Board("갤러리", "https://gallery.sejong.ac.kr/gallery/notice/notice.do", "GENERAL"),
    Board("일반대학원", "https://graduate.sejong.ac.kr/graduate/information/notice.do", "ACADEMIC"),
    Board("경영전문대학원", "https://mba.sejong.ac.kr/mba/information/BGIS01_01.do", "ACADEMIC"),
    Board("공공정책대학원", "https://pub.sejong.ac.kr/pub/information/PGIS01_01.do", "ACADEMIC"),
    Board("교육대학원", "https://edu.sejong.ac.kr/edu/information/EGIS01_01.do", "ACADEMIC"),
    Board("관광대학원", "https://tourgrad.sejong.ac.kr/tourgrad/information/TGIS01_01.do", "ACADEMIC"),
    Board("융합예술대학원", "https://arts.sejong.ac.kr/arts/information/AGIS01_01.do", "ACADEMIC"),
    Board("산업대학원", "https://gsi.sejong.ac.kr/gsi/people/notice.do", "ACADEMIC"),
]
