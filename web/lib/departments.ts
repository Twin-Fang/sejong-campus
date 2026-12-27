// 세종대학교 학부의 단과대학과 학과·전공. 화면의 학과 고르기에 쓴다.
// 출처: 학교 누리집의 "대학·대학원" 메뉴(https://www.sejong.ac.kr/kor/college/academics.do), 2026-12-21에 읽음.
// 학과 이름은 바뀐다. 서버가 목록을 내려주게 되면 이 상수를 그 응답으로 바꾼다.
// 손댄 곳: 학부 아래 전공은 "학부 이름 + 전공 이름 + 전공"으로 붙였다(누리집에는 "국제학부 > 영어데이터융합"처럼 적혀 있다).
// 누리집에 "콘텐츠소프트웨어학과/소프트웨어학과"로 한 줄에 적힌 것은 둘로 나눴다. 대학원과 계열별 통합모집은 뺐다.
import { normalizeSearchText, searchMatcher } from "./searchText";

export type Department = { college: string; name: string };
export const DEPARTMENTS: readonly Department[] = [
  { college: "인문과학대학", name: "국어국문학과" },
  { college: "인문과학대학", name: "국제학부 영어데이터융합전공" },
  { college: "인문과학대학", name: "국제학부 국제일본학전공" },
  { college: "인문과학대학", name: "국제학부 중국통상학전공" },
  { college: "인문과학대학", name: "역사학과" },
  { college: "인문과학대학", name: "교육학과" },
  { college: "인문과학대학", name: "글로벌인재학부 한국언어문화전공" },
  { college: "인문과학대학", name: "글로벌인재학부 국제통상전공" },
  { college: "인문과학대학", name: "글로벌인재학부 국제협력전공" },
  { college: "사회과학대학", name: "행정학과" },
  { college: "사회과학대학", name: "미디어커뮤니케이션학과" },
  { college: "사회과학대학", name: "법학과" },
  { college: "경영경제대학", name: "경영학부" },
  { college: "경영경제대학", name: "경제학과" },
  { college: "호텔관광대학", name: "호텔관광외식경영학부 호텔관광경영학전공" },
  { college: "호텔관광대학", name: "호텔관광외식경영학부 외식경영학전공" },
  { college: "호텔관광대학", name: "호텔외식관광프랜차이즈경영학과" },
  { college: "호텔관광대학", name: "조리서비스경영학과" },
  { college: "호텔관광대학", name: "호텔외식비즈니스학과" },
  { college: "자연과학대학", name: "수학통계학과" },
  { college: "자연과학대학", name: "물리천문학과" },
  { college: "자연과학대학", name: "화학과" },
  { college: "생명과학대학", name: "생명시스템학부 식품생명공학전공" },
  { college: "생명과학대학", name: "생명시스템학부 바이오융합공학전공" },
  { college: "생명과학대학", name: "생명시스템학부 바이오산업자원공학전공" },
  { college: "생명과학대학", name: "스마트생명산업융합학과" },
  { college: "인공지능융합대학", name: "AI융합전자공학과" },
  { college: "인공지능융합대학", name: "반도체시스템공학과" },
  { college: "인공지능융합대학", name: "컴퓨터공학과" },
  { college: "인공지능융합대학", name: "정보보호학과" },
  { college: "인공지능융합대학", name: "양자지능정보학과" },
  { college: "인공지능융합대학", name: "창의소프트학부 디자인이노베이션전공" },
  { college: "인공지능융합대학", name: "창의소프트학부 만화애니메이션텍전공" },
  { college: "인공지능융합대학", name: "지능IoT학과" },
  { college: "인공지능융합대학", name: "사이버국방학과" },
  { college: "인공지능융합대학", name: "국방AI로봇융합공학과" },
  { college: "인공지능융합대학", name: "인공지능데이터사이언스학과" },
  { college: "인공지능융합대학", name: "AI로봇학과" },
  { college: "인공지능융합대학", name: "지능정보융합학과" },
  { college: "인공지능융합대학", name: "콘텐츠소프트웨어학과" },
  { college: "인공지능융합대학", name: "소프트웨어학과" },
  { college: "공과대학", name: "건축공학과" },
  { college: "공과대학", name: "건축학과" },
  { college: "공과대학", name: "건설환경공학과" },
  { college: "공과대학", name: "환경융합공학과" },
  { college: "공과대학", name: "에너지자원공학과" },
  { college: "공과대학", name: "기계공학과" },
  { college: "공과대학", name: "우주항공시스템공학부 우주항공공학전공" },
  { college: "공과대학", name: "우주항공시스템공학부 지능형드론융합전공" },
  { college: "공과대학", name: "우주항공시스템공학부 항공시스템공학전공" },
  { college: "공과대학", name: "나노신소재공학과" },
  { college: "공과대학", name: "양자원자력공학과" },
  { college: "공과대학", name: "국방AI융합시스템공학과" },
  { college: "예체능대학", name: "회화과" },
  { college: "예체능대학", name: "패션디자인학과" },
  { college: "예체능대학", name: "음악과" },
  { college: "예체능대학", name: "체육학과" },
  { college: "예체능대학", name: "무용과" },
  { college: "예체능대학", name: "영화예술학과" },
  { college: "대양휴머니티칼리지", name: "자유전공학부" },
  { college: "대양글로벌칼리지", name: "글로벌자유전공학부" },
  { college: "대양글로벌칼리지", name: "국제인문사회학부 한국언어문화교육전공" },
  { college: "대양글로벌칼리지", name: "국제인문사회학부 국제통상전공" },
  { college: "대양글로벌칼리지", name: "국제인문사회학부 국제협력전공" },
  { college: "대양글로벌칼리지", name: "융합기술학부 AI소프트웨어전공" },
  { college: "대양글로벌칼리지", name: "융합기술학부 스마트모빌리티전공" },
  { college: "대양글로벌칼리지", name: "엔터테인먼트콘텐츠학부 케이팝엔터테인먼트전공" },
  { college: "대양글로벌칼리지", name: "엔터테인먼트콘텐츠학부 공연영상콘텐츠전공" },
  { college: "대양글로벌칼리지", name: "엔터테인먼트콘텐츠학부 현대음악전공" },
];

/** 적은 글자가 들어 있는 학과. 이름이 그 글자로 시작하는 것을 먼저 준다. 빈 글자면 빈 목록. */
export function findDepartments(query: string, limit = 6): Department[] {
  const q = normalizeSearchText(query);
  if (!q) return [];
  const matches = searchMatcher(query);
  const hits = DEPARTMENTS.filter((d) => matches(d.name));
  const starts = (d: Department) => (normalizeSearchText(d.name).startsWith(q) ? 0 : 1);
  return [...hits].sort((a, b) => starts(a) - starts(b)).slice(0, limit);
}
