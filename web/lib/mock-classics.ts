// 고전독서 시험 예약의 고정 응답. 학교에 아무것도 보내지 않는다. 책은 실제 목록이고 인증 상태와 자리는 지어낸 값이다. 새로 고치면 처음으로 돌아간다.
// sessionStorage의 cg_mock_case: classic-fail은 불러오지 못함, classic-none은 시험 없음, classic-full은 그사이 자리가 참, classic-reject는 학교가 거절, classic-unknown은 결과를 모름, school-login은 학교 접속 끊김.
import { ApiError, type ClassicBook, type ClassicExam, type ClassicProgress, type ClassicReservation } from "./api";
import { checkSchool, isCase } from "./mock-classrooms";
import { localDate } from "./saves";

const wait = () => new Promise<void>((r) => setTimeout(r, 150));
const AREAS = ["서양의 역사와 사상", "동양의 역사와 사상", "동서양의 문학", "과학 사상"];
const CERTIFIED = ["리바이어던", "예루살렘의 아이히만", "한 젊은 유학자의 초상", "북학의", "농담"];
const FAILED: Record<string, number> = { "국화와 칼": 40, "총, 균, 쇠": 30 };
const PLACE = "광개토관 108B호 고전독서인증센터";
let reservations: ClassicReservation[] = [];

function books(): ClassicBook[] {
  return BOOKS.map(([code, title, author]) => ({
    code, title, author, area: AREAS[Number(code[0]) - 1], lastScore: FAILED[title] ?? (title === "슬픈 열대" ? 20 : null),
    state: CERTIFIED.includes(title) ? "CERTIFIED" : reservations.some((r) => r.title === title) ? "RESERVED" : title === "슬픈 열대" ? "USED_UP" : title in FAILED ? "RETRY" : "NEW",
  }));
}
function exams(): ClassicExam[] {
  if (isCase("classic-none")) return [];
  const now = new Date();
  return Array.from({ length: 30 }, (_, i) => new Date(now.getFullYear(), now.getMonth(), now.getDate() + i + 1))
    .filter((d) => ![0, 3, 6].includes(d.getDay()))
    .flatMap((d) => ["11:00", "11:30", "13:30", "14:00", "14:30", "15:00"].map((start, i) => ({ id: i === 2 ? null : `E-${localDate(d)}-${start}`, date: localDate(d), start, place: PLACE, applied: i === 2 ? 16 : (d.getDate() * 3 + i * 5) % 16, capacity: 16 })));
}
async function school() {
  await wait();
  checkSchool();
  if (isCase("classic-fail")) throw new ApiError(503, "CLASSICS_UNAVAILABLE", "고전독서인증센터에 연결하지 못했어요. 잠시 뒤 다시 시도해 주세요.");
}

export async function getClassicProgress(): Promise<ClassicProgress> {
  await school();
  return { areas: [[4, 2], [2, 2], [3, 1], [1, 0]].map(([required, certified], i) => ({ name: AREAS[i], required, certified })), reservations };
}
export async function getClassicBooks() { await school(); return isCase("classic-none") ? [] : books(); }
export async function getClassicExams() { await school(); return exams(); }
export async function reserveClassicExam({ bookCode, examId, date }: { bookCode: string; examId: string; date: string }): Promise<ClassicReservation> {
  await school();
  if (isCase("classic-full")) throw new ApiError(409, "EXAM_FULL", "방금 이 시간의 자리가 다 찼어요. 다른 시간을 골라 주세요.");
  if (isCase("classic-reject")) throw new ApiError(409, "EXAM_REJECTED", "학교가 예약을 받아 주지 않았어요. 이번 주에 이미 예약했거나, 예약한 시험을 보지 않아 한 달 동안 예약이 막혔을 수 있어요.");
  if (isCase("classic-unknown")) throw new ApiError(502, "RESERVATION_UNCONFIRMED", "예약이 됐는지 확인하지 못했어요. 다시 신청하기 전에 내 예약을 먼저 확인해 주세요.");
  const { start } = exams().find((e) => e.id === examId)!;
  const made = { id: "R-1", title: books().find((b) => b.code === bookCode)!.title, date, start, end: start.endsWith("30") ? `${Number(start.slice(0, 2)) + 1}:00` : `${start.slice(0, 2)}:30`, place: PLACE, cancelable: true };
  reservations = [...reservations, made];
  return made;
}
export async function cancelClassicExam(id: string): Promise<void> { await school(); reservations = reservations.filter((r) => r.id !== id); }

const BOOKS: [string, string, string][] = [
  ["1002", "플라톤의 국가", "플라톤"],
  ["1003", "정치학", "아리스토텔레스"],
  ["1004", "키케로의 의무론", "키케로"],
  ["1006", "성어거스틴의 고백록", "아우구스티누스"],
  ["1009", "신기관", "베이컨"],
  ["1012", "리바이어던", "홉스"],
  ["1013", "통치론", "로크"],
  ["1016", "사회계약론", "장 자크 루소"],
  ["1018", "존 스튜어트 밀 자유론", "밀"],
  ["1022", "종교의 자연사", "흄"],
  ["1024", "프로테스탄티즘의 윤리와 자본주의 정신", "막스 베버"],
  ["1026", "미국의 민주주의 1", "토크빌"],
  ["1028", "역사란 무엇인가", "E.H.카"],
  ["1029", "도덕적 인간과 비도덕적 사회", "니버"],
  ["1030", "성과 속", "엘리아데"],
  ["1031", "소유냐 삶이냐", "에리히 프롬"],
  ["1033", "국화와 칼", "루스 베네딕트"],
  ["1035", "슬픈 열대", "레비스트로스"],
  ["1036", "자본주의, 사회주의, 민주주의", "슘페터"],
  ["1038", "서양미술사", "곰브리치"],
  ["1039", "성의 역사 1", "푸코"],
  ["1040", "감시와 처벌", "미셀 푸코"],
  ["1042", "역사의 종말", "프랜시스 후쿠야마"],
  ["1043", "종교의 의미와 목적", "월프레드 캔트웰 스미스"],
  ["1044", "낭만적 거짓과 소설적 진실", "르네 지라르"],
  ["1045", "오래된 미래", "노르베리 호지"],
  ["1049", "예루살렘의 아이히만", "한나 아렌트"],
  ["1050", "호모루덴스", "호이징하"],
  ["1057", "카를 마르크스", "이사야 벌린"],
  ["1058", "마음의 철학자 - 키르케고르 평전", "클레어 칼라일"],
  ["1059", "니체 - 그의 사상의 전기", "자프란스키"],
  ["1060", "홉스 - 리바이어던의 탄생", "마티니치"],
  ["1061", "바이마르 문화 - 내부자가 된 외부자", "피터 게이"],
  ["1062", "여성의 권리 옹호", "메리 울스톤크래프트"],
  ["1063", "인권의 발명", "린 헌트"],
  ["1064", "상상된 공동체", "베네딕트 앤더슨"],
  ["2001", "성학십도", "이황"],
  ["2005", "북학의", "박제가"],
  ["2010", "삼국유사", "일연"],
  ["2013", "논어-슬기바다1", "공자"],
  ["2014", "맹자-슬기바다2", "맹자"],
  ["2015", "대학·중용-슬기바다3", "주희"],
  ["2016", "노자의 목소리로 듣는 도덕경", "노자"],
  ["2017", "장자", "장자"],
  ["2018", "사기열전 1", "사마천"],
  ["2019", "생활의 발견", "린위탕"],
  ["2020", "대동서", "강유위"],
  ["2022", "한 젊은 유학자의 초상", "뚜 웨이밍"],
  ["2024", "춘추좌전(상)", "좌구명"],
  ["2026", "산해경", "정재서"],
  ["2030", "채근담", "홍자성"],
  ["2032", "백범일지", "김구"],
  ["2033", "흙 속에 저 바람 속에", "이어령"],
  ["2034", "한국통사", "박은식"],
  ["2035", "한국전쟁의 발발과 기원1", "박명림"],
  ["2036", "정선 목민심서", "정약용"],
  ["3001", "젊은 예술가의 초상", "제임스 조이스"],
  ["3003", "구토", "사르트르"],
  ["3007", "실락원", "밀턴"],
  ["3008", "파우스트", "괴테"],
  ["3009", "일리아스/오디세이아", "호메로스"],
  ["3010", "원전으로 읽는 변신이야기", "오비디우스"],
  ["3012", "인간의 조건", "앙드레 말로"],
  ["3013", "양철북", "귄터 그라스"],
  ["3015", "페스트", "알베르 까뮈"],
  ["3016", "카라마조프씨네 형제들", "도스트엡스키"],
  ["3019", "백년동안의 고독", "가브리엘 마르케스"],
  ["3023", "열하일기", "박지원"],
  ["3024", "서유견문 · 파한집", "유길준, 이인로"],
  ["3026", "난중일기", "이순신"],
  ["3028", "천변풍경", "박태원"],
  ["3031", "변신인형", "왕멍"],
  ["3032", "주홍글씨", "나다나엘 호손"],
  ["3033", "걸리버여행기", "조너선 스위프트"],
  ["3034", "모비딕", "허먼 멜빌"],
  ["3036", "픽션들", "호르헤 루이스 보르헤스"],
  ["3037", "농담", "밀란 쿤데라"],
  ["3039", "삼대", "염상섭"],
  ["3042", "당신들의 천국", "이청준"],
  ["3043", "장미의 이름(상·하)", "옴베르트에코"],
  ["3044", "적과 흑", "스탕달"],
  ["3050", "채식주의자", "한강"],
  ["3051", "체호프 희곡선", "안톤 체호프"],
  ["3052", "그 많던 싱아는 누가 다 먹었을까", "박완서"],
  ["3053", "청구야담 (상, 하)", "작자 미상"],
  ["3054", "단테의 신곡 (상, 하)", "단테 알리기에리"],
  ["3055", "만엔 원년의 풋볼", "오에 겐자부로"],
  ["3056", "리어왕", "윌리엄 셰익스피어"],
  ["4003", "종의 기원", "다윈"],
  ["4005", "부분과 전체", "하이젠베르크"],
  ["4007", "과학혁명의 구조", "쿤"],
  ["4009", "카오스", "제임스 글리크"],
  ["4010", "코스모스", "칼 세이건"],
  ["4011", "총, 균, 쇠", "제러드 다이아몬드"],
  ["4012", "엔트로피", "제러미 리프킨"],
  ["4017", "거의 모든 것의 역사", "빌 브라이슨"],
  ["4018", "시간의 역사", "스티븐 호킹"],
  ["4019", "지구의 정복자", "에드워드 윌슨"]
];
