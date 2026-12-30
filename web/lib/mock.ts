// 개발용 고정 응답. 입력한 학번과 비밀번호는 어디에도 보내지 않고 저장하지 않는다.
// 로그인했는지는 sessionStorage의 표시 하나로만 둔다(탭을 닫으면 사라진다).
import { ROWS, shapeRow } from "./buildings";
import { ApiError, type Academic, type Activity, type AvatarCode, type BuildingDetail, type BuildingPart, type Cafeteria, type CampusEvent, type CampusMapData, type Competency, type CompetencyAverage, type ContestRecommendation, type DocumentCard, type Facility, type GraduateSchool, type GraduationPlan, type HomeData, type Introduction, type NextCourses, type LoginResult, type Me, type NoticeDetail, type OpenPage, type Profile, type PublicProfile, type SaveCard, type SearchResponse, type SearchSource, type PastQuestion, type Professor, type Recommended, type Recruitment, type UpcomingNotice, type Lecture, type Term, type Timetable, type ReviewedCourse } from "./api";
import { INTERESTS, interestLabel } from "./interests";
import { getAdminMe } from "./mock-admin";
import { act } from "./mock-admin-members";
import { unproject } from "./map/project";
import { openNow, type CollectedNotice } from "./open";
import { withMain, withoutTimetable } from "./timetable";
import { activity, closingToday, knowledge, noticeDetail, recommended, unlocks, type Ctx } from "./mock-notices";

const KEY = "cg_mock_me";
const TICKET = "mock-ticket";
const wait = <T,>(value: T) => new Promise<T>((r) => setTimeout(() => r(value), 150));
const fail = (status: number, reason: string, message: string) => new Promise<never>((_, r) => setTimeout(() => r(new ApiError(status, reason, message)), 150));

const failures = new Map<string, number>(); // 학번마다 틀린 횟수. 화면을 새로 고치면 비워진다
let remaining = 109; // 남은 크레딧. 질문마다 1씩 쓴다
let outage = true; // "장애"가 든 질문은 처음 한 번만 503이다

// 2026-12-23에 로그인하면 2027-03-01 0시에 끝난다(학기 끝). 화면은 하루 앞 날짜를 적는다.
function semesterEnd(now = new Date()): string {
  const y = now.getFullYear(), m = now.getMonth() + 1;
  const end = m < 3 ? `${y}-03-01` : m < 9 ? `${y}-09-01` : `${y + 1}-03-01`;
  return `${end}T00:00:00+09:00`;
}
function student(name: string, enrollmentStatus: string, interests: string[], careerGoal: string, profile: Partial<Profile> = {}): Me {
  return {
    id: "00000000-0000-4000-8000-000000000001", name, major: "소프트웨어학과", grade: "3", enrollmentStatus, role: "STUDENT",
    interests: interests.map((code) => ({ code, label: interestLabel(code) })), careerGoal, sessionExpiresAt: semesterEnd(), remainingToday: remaining, freeQuestions: 0, credit: remaining, dailyReward: 0, admissionYear: "20", communityConsented: false, introduction: null, avatar: "GATE", photoUrl: null, profileHidden: false, searchable: true, gpaFromSchool: false,
    ...NO_PROFILE, ...profile,
  };
}
const NO_PROFILE: Profile = { gpa: null, language: null, secondMajor: null };
/** 로그인 전에는 개인 값(내 관심, 저장 여부)을 채우지 않는다 */
const signedIn = () => sessionStorage.getItem(KEY) !== null;
const store = (me: Me | null) => (me ? sessionStorage.setItem(KEY, JSON.stringify(me)) : sessionStorage.removeItem(KEY));

export function login(studentId: string, _password: string, captchaToken?: string): Promise<LoginResult> {
  const sid = studentId.trim();
  if (!sid) return fail(401, "INVALID_STUDENT_ID", "학번이나 교번을 입력해 주세요.");
  const fails = failures.get(sid) ?? 0;
  if (fails >= 3) return fail(429, "TOO_MANY_ATTEMPTS", "내일 다시 로그인할 수 있어요. 오늘 쓸 수 있는 3번을 모두 썼어요.");
  if (fails >= 1 && captchaToken !== "ok") return fail(401, "CAPTCHA_REQUIRED", "사람인지 먼저 확인해 주세요.");
  if (sid === "20000001") return wait({ status: "CONSENT_REQUIRED", ticket: TICKET, items: ["studentId", "name", "major", "grade", "enrollmentStatus", "password", "competency", "academic", "questionHistory"] });
  if (sid === "20000002") { store(student("테스트학생2", "재학", ["SCHOLARSHIP", "CONTEST", "EDUCATION"], "백엔드 개발자", { language: { test: "토익", score: 850 } })); return wait({ status: "LOGGED_IN" }); }
  if (sid === "20000003") return fail(423, "ACCOUNT_LOCKED", "학교 포털 계정이 잠겨 있어요. 포털에서 비밀번호를 다시 설정하면 로그인할 수 있어요.");
  if (sid === "20000004") return fail(503, "PORTAL_UNAVAILABLE", "학교 포털에 연결하지 못했어요. 잠시 뒤 다시 시도해 주세요.");
  failures.set(sid, fails + 1);
  return fails + 1 >= 3
    ? fail(429, "TOO_MANY_ATTEMPTS", "내일 다시 로그인할 수 있어요. 오늘 쓸 수 있는 3번을 모두 썼어요.")
    : fail(401, "WRONG_CREDENTIALS", "학번이나 비밀번호가 달라요. 여러 번 틀리면 학교 포털 계정이 잠길 수 있어요.");
}

/** cg_mock_case가 unlock-fail이면 실패를 흉내 낸다 */
export async function unlockLogin(studentId: string): Promise<{ unlocked: boolean }> {
  if (testCase() === "unlock-fail") return fail(500, "INTERNAL_SERVER_ERROR", "서버에 문제가 발생했습니다");
  await getAdminMe();
  const unlocked = failures.delete(studentId);
  if (unlocked) await act("LOGIN_UNLOCK", `${studentId.slice(0, 2)}****${studentId.length < 8 ? "" : studentId.slice(-2)}`);
  return { unlocked };
}

export function signup(ticket: string, agreed: boolean, interests: string[], careerGoal: string, profile: Partial<Profile> = {}): Promise<void> {
  if (ticket !== TICKET) return fail(410, "TICKET_EXPIRED", "시간이 지나 처음부터 다시 해야 해요. 다시 로그인해 주세요.");
  if (!agreed) return wait(undefined);
  const known = new Set<string>(INTERESTS.map((i) => i.code));
  if (!interests.length || interests.some((c) => !known.has(c)) || careerGoal.length > 100) return fail(400, "INVALID_SIGNUP", "고른 내용을 다시 확인해 주세요.");
  if (!validProfile(profile)) return fail(400, "INVALID_PROFILE", "적은 값을 다시 확인해 주세요.");
  store(student("테스트학생1", "재학", interests, careerGoal.trim(), profile));
  return wait(undefined);
}

// 평점은 0~4.5, 어학 점수는 0 이상의 숫자, 학과는 이름이 있어야 한다. 화면이 막아도 여기서 한 번 더 본다
const validProfile = (p: Partial<Profile>) =>
  (p.gpa == null || (Number.isFinite(p.gpa) && p.gpa >= 0 && p.gpa <= 4.5)) && (p.language == null || (p.language.test.trim() !== "" && Number.isFinite(p.language.score) && p.language.score >= 0)) && (p.secondMajor == null || p.secondMajor.department.trim() !== "");
// 예전에 저장된 표시에는 직접 적는 값이 없어서 빈 값으로 채운다
const readMe = (): Me | null => { const raw = sessionStorage.getItem(KEY); return raw ? { ...NO_PROFILE, ...(JSON.parse(raw) as Me) } : null; };
/** 고친 평점이 없고 학교 성적을 받았으면 직전 학기 평점을 채운다 */
const withSchoolGpa = (me: Me): Me =>
  me.gpa !== null || academicWithdrawn || (me.name === "테스트학생1" && !academicReceived) ? me : { ...me, gpa: 4, gpaFromSchool: true };
export function getMe(): Promise<Me | null> {
  const me = readMe();
  return wait(me ? withSchoolGpa({ ...me, remainingToday: remaining, freeQuestions: 0, credit: remaining }) : null);
}
export function saveProfile({ careerGoal, ...patch }: Partial<Profile & { careerGoal: string | null }>): Promise<Me> {
  const me = readMe();
  if (!me) return fail(401, "LOGIN_REQUIRED", "로그인한 뒤에 다시 시도해 주세요.");
  if (!validProfile(patch)) return fail(400, "INVALID_PROFILE", "적은 값을 다시 확인해 주세요.");
  const next = { ...me, ...patch, careerGoal: careerGoal === undefined ? me.careerGoal : careerGoal ?? "" };
  store(next);
  return wait(withSchoolGpa({ ...next, remainingToday: remaining, freeQuestions: 0, credit: remaining }));
}
export function saveIntroduction(introduction: Introduction): Promise<Me> {
  const me = readMe();
  if (!me) return fail(401, "LOGIN_REQUIRED", "로그인한 뒤에 다시 시도해 주세요.");
  const next = { ...me, introduction };
  store(next);
  return wait({ ...next, remainingToday: remaining, freeQuestions: 0, credit: remaining });
}
export function consentCommunity(): Promise<void> {
  const me = readMe();
  if (me) store({ ...me, communityConsented: true });
  return wait(undefined);
}
export function saveAvatar(avatar: AvatarCode): Promise<Me> {
  const me = readMe();
  if (!me) return fail(401, "LOGIN_REQUIRED", "로그인한 뒤에 다시 시도해 주세요.");
  const next = { ...me, avatar };
  store(next);
  return wait({ ...next, remainingToday: remaining, freeQuestions: 0, credit: remaining });
}
export function getPublicProfile(memberId: string): Promise<PublicProfile> {
  const me = readMe();
  if (me?.id !== memberId || !me.introduction?.published) return fail(404, "RESOURCE_NOT_FOUND", "요청한 대상을 찾을 수 없습니다");
  return wait({ name: me.name, admissionYear: "20", major: me.major, interests: me.interests.map((i) => i.label), introduction: me.introduction, avatar: me.avatar, photoUrl: me.photoUrl });
}
export function addInterest(code: string): Promise<Me> {
  const me = readMe();
  if (!me) return fail(401, "LOGIN_REQUIRED", "로그인한 뒤에 다시 시도해 주세요.");
  if (!INTERESTS.some((i) => i.code === code)) return fail(400, "INVALID_INTEREST", "고른 내용을 다시 확인해 주세요.");
  const next = me.interests.some((i) => i.code === code) ? me : { ...me, interests: [...me.interests, { code, label: interestLabel(code) }] };
  store(next);
  return wait({ ...next, remainingToday: remaining, freeQuestions: 0, credit: remaining });
}
export function removeInterest(code: string): Promise<Me> {
  const me = readMe();
  if (!me) return fail(401, "LOGIN_REQUIRED", "로그인한 뒤에 다시 시도해 주세요.");
  const next = { ...me, interests: me.interests.filter((i) => i.code !== code) };
  store(next);
  return wait({ ...next, remainingToday: remaining, freeQuestions: 0, credit: remaining });
}
// 방금 가입한 학생은 동의 전의 화면을, 다른 학생은 점수가 있는 화면을 본다
let competencyConsented = false;
type OutsideRow = [title: string, source: string, organization: string, why: string, end: number | null];
const outside = (rows: OutsideRow[], category: "CONTEST" | "ACTIVITY", block: number): Promise<ContestRecommendation[]> =>
  wait(rows.map(([title, source, organization, why, end], n) => ({
    notice: { id: `00000000-0000-4000-8000-000000000${block + n}`, title, url: `https://example.com/${category.toLowerCase()}/${n}`, category, source, organization, status: "CURRENT", postedAt: day(-n), applyEnd: end === null ? null : day(end) },
    saved: false, why,
  })));
export function getContests(): Promise<ContestRecommendation[]> {
  return outside([
    ["2027 청년 시나리오·웹툰 스토리 공모전", "링커리어", "한빛문화재단", "내 전공, 희망 진로와 가까운 문학/시나리오 공모전이에요.", 8],
    ["전력 사용량 예측 AI 경진대회", "데이콘", "늘봄에너지연구원", "희망 진로와 가까운 데이터 분석 대회예요.", 3],
    ["캠퍼스 자원 절약 아이디어 해커톤", "링커리어", "푸른지구협회", "고른 관심 분야의 해커톤이에요.", 12],
    ["대학생 공공데이터 시각화 공모전", "링커리어", "새길정보원", "내 전공과 가까운 공모전이에요.", 20],
    ["추천 시스템 성능 겨루기", "데이콘", "모아커머스", "희망 진로와 가까운 대회예요.", 34],
  ], "CONTEST", 200);
}
export function getActivities(): Promise<ContestRecommendation[]> {
  return outside([
    ["늘봄 대학생 IT 서포터즈 7기 모집", "링커리어", "늘봄에너지연구원", "희망 진로와 가까운 개발 분야 서포터즈예요.", 5],
    ["지역 아동센터 코딩 멘토링 봉사", "링커리어", "푸른지구협회", "내 전공을 살릴 수 있는 교육 봉사예요.", 2],
    ["새길 청년 테크 기자단", "링커리어", "새길정보원", "고른 관심 분야의 기자단이에요.", 11],
    ["모아커머스 앱 사용성 평가단", "링커리어", "모아커머스", "희망 진로와 가까운 활동이에요.", null],
  ], "ACTIVITY", 300);
}
export function getCompetency(): Promise<Competency> {
  if (readMe()?.name === "테스트학생1") return wait({ consented: competencyConsented, result: null });
  const names = ["창의융합적사고", "논리비판적사고", "도전·혁신", "AI·디지털", "문제해결", "자기관리", "소통", "글로벌", "공동체의식"];
  const mine = [90, 260, 30, 0, 240, 300, 80, 0, 0];
  const average = (base: CompetencyAverage["base"], memberCount: number, values: number[]): CompetencyAverage =>
    ({ base, memberCount, values: Object.fromEntries(names.map((name, i) => [name, values[i]])) });
  const averages = [
    average("ALL", 25, [120.4, 180.8, 24, 18.5, 210.2, 190.6, 95.4, 20, 32.5]),
    average("MAJOR", 8, [150.4, 210.5, 30, 30, 193.1, 217.9, 101.9, 10, 22.5]),
    average("GRADE", 6, [160.2, 220.8, 28.3, 25, 222, 232.6, 92.1, 30, 42.5]),
  ];
  return wait({ consented: true, result: { total: 1000, scores: names.map((name, i) => ({ name, mine: mine[i] })), fetchedAt: new Date().toISOString(), ranking: { topPercent: 32, memberCount: 25, gapToNext: 40 }, averages } });
}
export function consentCompetency(): Promise<void> { competencyConsented = true; return wait(undefined); }
// 방금 가입한 학생은 성적을 받기 전의 화면을 본다
let academicReceived = false;
/** 비밀번호가 wrong이면 틀린 경우를 본다 */
export function receiveAcademic(password: string): Promise<Academic> {
  if (password === "wrong") return fail(401, "WRONG_CREDENTIALS", "학번이나 비밀번호가 달라요. 여러 번 틀리면 학교 포털 계정이 잠길 수 있어요.");
  academicReceived = true;
  academicWithdrawn = false;
  return getAcademic();
}
let academicWithdrawn = false;
export function withdrawAcademicConsent(): Promise<void> { academicWithdrawn = true; academicReceived = false; return wait(undefined); }
export function getGraduationPlan(): Promise<GraduationPlan> {
  return wait({ headline: "전공선택과 영어 인증이 가장 많이 남아 있어요.", steps: [
    { title: "취창업과진로설계 듣기", reason: "공통교양 필수에서 이 과목 하나만 남았어요." },
    { title: "영어 인증 통과하기", reason: "영어 졸업 인증이 아직 불합격이에요." },
    { title: "전공선택 21학점 더 듣기", reason: "기준 42학점 가운데 21학점이 남았어요." },
  ] });
}
export function getNextCourses(): Promise<NextCourses> {
  const none = { schedule: null, instructor: null };
  return wait({ term: { year: 2027, code: "10", name: "1학기" }, courses: [
    { courseNumber: "3", sections: [{ section: "001", department: "소프트웨어학과", ...none }, { section: "002", department: "소프트웨어학과", ...none }, { section: "003", department: "소프트웨어학과", ...none }] },
    { courseNumber: "4", sections: [{ section: "001", department: "소프트웨어학과", schedule: "월수16:30-18:00", instructor: "홍길동" }, { section: "001", department: "컴퓨터공학과", schedule: "화목13:30-15:00", instructor: null }, { section: "003", department: "소프트웨어학과", ...none }] },
    { courseNumber: "6", sections: [{ section: "001", department: "소프트웨어학과", ...none }] },
  ] });
}
export function getAcademic(): Promise<Academic> {
  if (academicWithdrawn) return wait({ consented: false, result: null });
  if (readMe()?.name === "테스트학생1" && !academicReceived) return wait({ consented: true, result: null });
  const course = (name: string, category: string, credits: number, grade: string, gradePoint: number | null) =>
    ({ courseNumber: "000000", name, category, area: "", credits, grade, gradePoint });
  const now = (name: string, category: string, credits: number, days: string, start: string, end: string, room: string) =>
    ({ courseNumber: "000000", section: "001", name, category, credits, slots: [...days].map((d) => ({ day: d, start, end, professor: "홍길동", room })) });
  return wait({ consented: true, result: {
    summary: { averageGrade: 3.79, majorAverageGrade: 4.0, earnedCredits: 16, majorCredits: 9, generalCredits: 7 },
    semesters: [
      { term: { year: 2026, code: "10", name: "1학기" }, averageGrade: 4.0, credits: 9, courses: [course("자료구조및실습", "전필", 3, "A+", 4.5), course("컴퓨터네트워크", "전선", 3, "B+", 3.5), course("확률통계및프로그래밍", "전선", 3, "A0", 4.0)] },
      { term: { year: 2025, code: "20", name: "2학기" }, averageGrade: 3.4, credits: 7, courses: [course("서양철학:쟁점과토론", "공필", 3, "B+", 3.5), course("일반물리학", "기필", 2, "B0", 3.0), course("취창업과진로설계", "공필", 2, "P", null)] },
    ],
    currentTerm: { year: 2026, code: "20", name: "2학기" },
    currentCourses: [now("운영체제", "전필", 3, "월수", "09:00", "10:30", "센B201"), now("데이터베이스", "전선", 3, "화목", "10:30", "12:00", "광106"), now("인공지능", "전선", 3, "월수", "13:30", "15:00", "충308"), now("캡스톤디자인", "전필", 3, "금", "14:00", "17:00", "센B112"), now("온라인교양", "교선", 2, "", "", "", "")],
    graduation: {
      credits: [{ name: "전공필수", required: 30, earned: 30, lacking: 0 }, { name: "전공선택", required: 42, earned: 21, lacking: 21 }, { name: "총학점", required: 120, earned: 75, lacking: 45 }],
      certifications: [{ name: "영어", status: "불합격" }, { name: "고전독서", status: "불합격" }, { name: "소프트웨어", status: "불합격" }, { name: "졸업작품", status: "미신청" }],
      requiredGroups: [
        { category: "공필", requiredCount: 3, courses: [{ courseNumber: "1", name: "대학영어", state: "DONE" }, { courseNumber: "2", name: "신입생세미나A", state: "DONE" }, { courseNumber: "3", name: "취창업과진로설계", state: "NOT_TAKEN" }] },
        { category: "균필", requiredCount: 1, courses: [{ courseNumber: "4", name: "한국현대사", state: "NOT_TAKEN" }, { courseNumber: "5", name: "동서양의사상과윤리", state: "NOT_TAKEN" }, { courseNumber: "6", name: "세계사", state: "NOT_TAKEN" }] },
        { category: "균필", requiredCount: 1, courses: [{ courseNumber: "7", name: "우주와문명", state: "TAKING" }, { courseNumber: "8", name: "융합과학탐구", state: "NOT_TAKEN" }] },
        { category: "기필", requiredCount: 2, courses: [{ courseNumber: "9", name: "공업수학1", state: "DONE" }, { courseNumber: "10", name: "일반물리학1", state: "DONE" }] },
      ],
    },
    fetchedAt: new Date().toISOString(),
  } });
}
const lecture = (n: number, name: string, category: string, department: string, instructor: string, room: string, days: string, start: string, end: string): Lecture =>
  ({ key: `00000${n}-001-1`, courseNumber: `00000${n}`, section: "001", name, category, credits: 3, department, gradeLevel: "3", instructor, room, slots: [...days].map((day) => ({ day, start, end })) });
const LECTURES = [
  lecture(1, "운영체제", "전필", "소프트웨어학과", "홍길동", "센B201", "월수", "09:00", "10:30"), lecture(2, "컴퓨터구조", "전필", "소프트웨어학과", "김하늘", "센B106", "월수", "10:00", "11:30"),
  lecture(3, "데이터베이스", "전선", "소프트웨어학과", "이바다", "광106", "화목", "13:30", "15:00"), lecture(4, "캡스톤디자인", "전필", "소프트웨어학과", "", "", "", "", ""),
  lecture(5, "세계사", "균필", "대양휴머니티칼리지", "박나무", "집408", "금", "10:00", "12:00"),
];
let timetables: Timetable[] = [];
const TAKEN_TERMS: Term[] = [{ year: 2026, code: "10", name: "1학기" }, { year: 2025, code: "20", name: "2학기" }];
export const getTimetables = (): Promise<{ terms: Term[]; timetables: Timetable[] }> => wait({ terms: [{ year: 2027, code: "10", name: "1학기" }, { year: 2026, code: "20", name: "2학기" }, ...TAKEN_TERMS.filter((term) => timetables.some((it) => it.year === term.year && it.termCode === term.code))], timetables });
export function importTimetables() {
  const fresh = TAKEN_TERMS.filter((term) => !timetables.some((it) => it.id === `taken${term.year}${term.code}`));
  timetables = [...timetables, ...fresh.map((term) => ({ id: `taken${term.year}${term.code}`, year: term.year, termCode: term.code, name: "들은 시간표", main: true, lectures: [LECTURES[0], LECTURES[2], LECTURES[3]], missingCount: 0 }))];
  return getTimetables();
}
export function searchLectures(query: string): Promise<{ total: number; lectures: Lecture[]; reviews: ReviewedCourse[] }> {
  const found = LECTURES.filter((it) => (query ? `${it.name}${it.instructor}${it.department}${it.courseNumber}`.includes(query.trim()) : it.department === "소프트웨어학과"));
  return wait({ total: found.length, lectures: found, reviews: [] });
}
export function saveTimetable(id: string | null, { lectureKeys, ...rest }: { year: number; termCode: string; name: string; lectureKeys: string[] }): Promise<Timetable> {
  const others = timetables.filter((it) => it.id !== id && it.year === rest.year && it.termCode === rest.termCode);
  const saved = { ...rest, main: !others.some((it) => it.main), id: id ?? `t${Date.now()}`, lectures: LECTURES.filter((it) => lectureKeys.includes(it.key)), missingCount: 0 };
  timetables = id ? timetables.map((it) => (it.id === id ? saved : it)) : [...timetables, saved];
  return wait(saved);
}
export function setMainTimetable(id: string): Promise<void> { timetables = withMain(timetables, id); return wait(undefined); }
export function deleteTimetable(id: string): Promise<void> { timetables = withoutTimetable(timetables, id); return wait(undefined); }
export function logout(): Promise<void> { store(null); return wait(undefined); }
export function withdraw(): Promise<void> { store(null); return wait(undefined); }

// 날짜는 읽을 때 오늘을 기준으로 만들어서 낡지 않는다
function day(offset: number): string {
  const d = new Date(); d.setDate(d.getDate() + offset);
  return `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, "0")}-${String(d.getDate()).padStart(2, "0")}`;
}
const savedId = (n: number) => `00000000-0000-4000-8000-0000000001${String(n).padStart(2, "0")}`;
export function getSaves(): Promise<SaveCard[]> {
  // 방금 가입한 학생은 저장한 것이 없다(빈 화면을 보는 길)
  if (sessionStorage.getItem(KEY)?.includes("테스트학생1")) return wait([]);
  const card = (n: number, title: string, category: string, organization: string, status: SaveCard["status"], end: number | null): SaveCard => ({
    id: savedId(n), title, url: `https://example.com/notice/${n}`, category, organization,
    status, postedAt: day(-10 - n), applyEnd: end === null ? null : day(end), savedAt: new Date(Date.now() - n * 3600_000).toISOString(),
  });
  return wait([
    card(1, "2027-1학기 국가장학금 2차 신청 안내", "SCHOLARSHIP", "학생지원처", "CURRENT", 0),
    card(2, "동계 현장실습 참여 학생 모집", "INTERNSHIP", "취업지원처", "CURRENT", 0),
    card(3, "교내 근로장학생 모집", "SCHOLARSHIP", "학생지원처", "CURRENT", 16),
    card(4, "교환학생 지원 서류 작성 요령", "EXCHANGE", "국제교류센터", "CURRENT", 6),
    card(5, "학생식당 방학 중 운영 시간", "GENERAL", "총무처", "CURRENT", null),
    card(6, "SW 해커톤 참가 팀 모집", "CONTEST", "SW중심대학사업단", "EXPIRED", -3),
    card(7, "겨울 계절학기 수강 정정 안내", "ACADEMIC", "교무처", "GONE", null),
    card(8, "창업 동아리 지원 사업 설명회", "STARTUP", "창업지원단", "UNCONFIRMED", null),
    card(9, "<b>공지</b> 꺾쇠가 든 제목은 글자 그대로 보여요", "GENERAL", "총무처", "CURRENT", null),
  ]);
}
// 고정 응답 위에서는 저장을 메모리에만 둔다. 새로 고치면 처음으로 돌아간다. 홈과 공지 상세가 같은 값을 본다.
const saveChanges = new Map<string, boolean>();
export function putSave(documentId: string): Promise<void> { saveChanges.set(documentId, true); return wait(undefined); }
export function deleteSave(documentId: string): Promise<void> { saveChanges.set(documentId, false); return wait(undefined); }

const uuid = (group: number, n: number) => `00000000-0000-4000-8000-0000${String(group).padStart(4, "0")}${String(n).padStart(4, "0")}`;
const doc = (n: number, title: string, category: string, organization: string, applyEnd: string | null, postedDaysAgo = 5): DocumentCard => ({
  id: uuid(2, n), title, url: `https://example.com/notice/${n}`, category, organization, status: "CURRENT", postedAt: day(-postedDaysAgo), applyEnd,
});
const ref = (name: string) => ({ id: uuid(1, ROWS.findIndex((b) => b.name === name)), name });
function campusEvents(): { now: CampusEvent[]; upcoming: CampusEvent[] } {
  // "지금"이 언제든 진행 중으로 보이게, 끝나는 시각을 두 시간 뒤 정각으로 잡는다
  const end = new Date(Date.now() + 2 * 3600_000);
  const in_ = signedIn();
  const later = (n: number, title: string, category: string, at: string, days: number, time: string, mine = false): CampusEvent =>
    ({ ...doc(n, title, category, "학생지원처", null), building: ref(at), alsoAt: [], start: `${day(days)}T${time}`, end: `${day(days)}T${time}`, timeKnown: true, mine: mine && in_ });
  return {
    now: [
      { ...doc(1, "AI 융합 세미나", "EDUCATION", "SW중심대학사업단", null), building: ref("대양AI센터"), alsoAt: [], start: `${day(0)}T10:00`, end: `${localIso(end).slice(0, 13)}:00`, timeKnown: true, mine: in_ },
      { ...doc(2, "동아리 연합 전시", "CLUB", "학생지원처", null, 8), building: ref("학생회관"), alsoAt: [ref("광개토관")], start: day(0), end: day(0), timeKnown: false, mine: false },
    ],
    upcoming: [
      later(3, "교환학생 설명회", "EXCHANGE", "집현관", 1, "15:00", true), later(4, "취업 특강: 데이터 직무", "INTERNSHIP", "대양AI센터", 2, "14:00"),
      later(5, "논문 검색 교육", "RESEARCH", "동천관 학술정보원", 2, "13:00"), later(6, "겨울 음악회", "GENERAL", "광개토관", 3, "19:00"),
    ],
  };
}
const ALL_NOTICES: [n: number, title: string, category: string, at: string][] = [
  [21, "대양AI센터 야간 출입 안내", "GENERAL", "대양AI센터"], [5, "학생식당 방학 중 운영 시간", "GENERAL", "학생회관"],
  [23, "방학 중 열람실 운영 시간", "GENERAL", "동천관 학술정보원"], [24, "컨벤션홀 대관 신청 안내", "GENERAL", "광개토관"],
];
const isAt = (e: CampusEvent, name: string) => e.building.name === name || e.alsoAt.some((b) => b.name === name);
// 검사에서만 쓰는 스위치: sessionStorage의 cg_mock_case가 map-fail, empty, gone이면 그 경우를 흉내 낸다
const testCase = () => sessionStorage.getItem("cg_mock_case");
// 검사용(cg_mock_case=relief): 땅 높이와 부분 덩어리를 그리는 틀을 보는 가짜 값이다. 실제 건물의 치수가 아니다
const box = ([x, y]: [number, number], r: number) => ([[x - r, y - r], [x + r, y - r], [x + r, y + r], [x - r, y + r]] as [number, number][]).map(unproject);
const middle = (pts: [number, number][]): [number, number] => [pts.reduce((t, p) => t + p[0], 0) / pts.length, pts.reduce((t, p) => t + p[1], 0) / pts.length];
const RELIEF: Record<string, (footprint: [number, number][]) => { base: number; parts: BuildingPart[] }> = {
  광개토관: () => ({ base: 12, parts: [] }),
  세종관: (f) => ({ base: 0, parts: [{ polygon: f.map(unproject), from: 0, to: 13.5 }, { polygon: box(middle(f), 4), from: 13.5, to: 30, roof: "hip", roofHeight: 5 }] }),
  애지헌: (f) => ({ base: 0, parts: [{ polygon: f.map(unproject), from: 0, to: 9, roof: "gable", roofHeight: 6 }] }),
};
// 모양을 보는 용도의 일부만. 실제 값은 서버가 학교 식당안내에서 가져온다
export function getCafeterias(): Promise<Cafeteria[]> {
  const menu = (name: string, price: string, date: string | null = null) => ({ date, meal: date && "중식", name, price });
  return wait([
    { name: "계절밥상", building: "군자관", floor: "6층", semesterHours: "평일 10:30~18:30, 주말·공휴일 휴무", vacationHours: "평일 10:30~18:30, 주말·공휴일 휴무", menus: [menu("얼갈이된장국 · 김치제육볶음 · 온두부", "7000", "2099-01-02")] },
    { name: "나루또", building: "학생회관", floor: "B1층", semesterHours: "평일 10:30~19:00 (15:00~16:30 쉼), 주말·공휴일 휴무", vacationHours: "평일 11:00~18:30 (15:30~16:30 쉼), 주말·공휴일 휴무", menus: [menu("우삼겹 된장찌개", "5000"), menu("치킨까스", "4500")] },
  ]);
}

// 모양을 보는 용도의 일부만. 식당 분류, 전화번호가 없는 곳, 한 건물에 여러 곳이 있는 경우를 담는다
export function getFacilities(): Promise<Facility[]> {
  const student = { building: "학생회관", latitude: 37.54975, longitude: 127.0752 };
  return wait([
    { ...student, name: "산들푸드", category: "식당", floor: "B1층", phone: "02-000-0000" },
    { ...student, name: "CU편의점", category: "편의점 및 매점", floor: "106호", phone: null },
    { ...student, name: "스타벅스", category: "커피전문점", floor: "1층", phone: "02-000-0000" },
    { name: "국민은행", category: "은행", building: "김원관", floor: "1층", phone: "02-000-0000", latitude: 37.5481858, longitude: 127.0733982 },
  ]);
}

// 지어낸 교수다. 값이 빠진 경우, 긴 연구분야, http가 아닌 홈페이지, "더 보기"가 나올 만큼의 수를 담는다
const professor = (id: string, name: string, departments: string[], researchField: string, rest: Partial<Professor> = {}): Professor =>
  ({ id, name, position: "교수", departments, major: "", researchField, office: "대양AI센터 000호", homepageUrl: "https://example.com/lab", sourceUrl: "https://example.com/professor", phdkimUrl: "https://example.com/phdkim", ...rest });
const PROFESSORS: Professor[] = [
  professor("p1", "홍길동", ["컴퓨터공학과", "인공지능데이터사이언스학과"], "인공지능, 컴퓨터 비전", { major: "인공지능" }),
  professor("p2", "김예시", ["건축공학과"], "", { position: "조교수", office: "", homepageUrl: null, phdkimUrl: null }),
  professor("p3", "이보기", ["우주항공시스템공학부 지능형드론융합전공"], Array.from({ length: 12 }, (_, i) => `자율비행 제어와 경로 계획 ${i + 1}`).join(", ") + ", Reinforcement-Learning-Based-Multi-Agent-Navigation", { position: "부교수" }),
  professor("p4", "박견본", ["호텔관광외식경영학부 호텔관광경영학전공"], "관광 데이터 분석", { homepageUrl: "javascript:alert(1)" }),
  ...Array.from({ length: 22 }, (_, i) => professor(`s${i + 1}`, `가상${i + 1}`, ["국어국문학과"], "한국 현대문학")),
];
/** 검사용(cg_mock_case=labs-fail, labs-empty) */
export function getProfessors(): Promise<Professor[]> {
  if (testCase() === "labs-fail") return fail(503, "UNAVAILABLE", "지금은 서버에 연결하지 못했어요. 잠시 뒤 다시 시도해 주세요.");
  return wait(testCase() === "labs-empty" ? [] : PROFESSORS);
}
export function getProfessor(id: string): Promise<Professor> {
  const found = PROFESSORS.find((p) => p.id === id);
  return found ? wait(found) : fail(404, "RESOURCE_NOT_FOUND", "연구실을 찾지 못했어요.");
}

// 지어낸 모집이다. 접수 중, 예정, 끝남, 날짜가 빈 것, 모집이 없는 곳, 아직 읽지 못한 곳을 하나씩 담는다
const recruitment = (state: Recruitment["state"], name: string, start: number | null, end: number | null, rest: Partial<Recruitment> = {}): Recruitment =>
  ({ name, state, applyStart: start === null ? null : day(start), applyEnd: end === null ? null : day(end), applyEndTime: null, examDate: end === null ? null : day(end + 9), resultDate: end === null ? null : day(end + 21), ...rest });
const graduateSchool = (name: string, introduction: string, departments: string[], recruitments: Recruitment[]): GraduateSchool =>
  ({ name, introduction, departments, recruitments, introductionUrl: "https://example.com/introduction", admissionUrl: "https://example.com/admission", checkedAt: new Date().toISOString() });
/** 검사용(cg_mock_case=graduate-fail, graduate-closed, graduate-notices-fail) */
export function getGraduateSchools(): Promise<GraduateSchool[]> {
  if (testCase() === "graduate-fail") return fail(503, "UNAVAILABLE", "지금은 서버에 연결하지 못했어요. 잠시 뒤 다시 시도해 주세요.");
  const closed = recruitment("CLOSED", "예시학년도 전기 1차", -40, -33), closedOnly = testCase() === "graduate-closed";
  const rounds = (...rows: Recruitment[]) => (closedOnly ? [closed] : rows);
  return wait([
    graduateSchool("일반대학원", "예시 소개예요. 학문의 이론과 응용 방법을 연구하는 대학원입니다.", Array.from({ length: 48 }, (_, i) => `예시${i + 1}학과`), rounds(closed, recruitment("OPEN", "예시학년도 전기 3차", -2, 5))),
    graduateSchool("경영전문대학원", "예시 소개예요. 전문경영인을 양성합니다.", ["예시 MBA(프랜차이즈 경영)", "Example Culture and Media MBA"], rounds(recruitment("OPEN", "예시학년도 전기 3차", -2, 0, { applyEndTime: "23:59" }))),
    graduateSchool("공공정책대학원", "예시 소개예요. 실천력 강한 융합 인재를 양성합니다.", ["예시복지학과", "예시부동산학과"], rounds(recruitment("OPEN", "예시학년도 전기 3차", -2, 5, { resultDate: null }))),
    graduateSchool("교육대학원", "예시 소개예요. 교육 전문가를 양성합니다.", ["예시상담", "예시교육(온라인과정)"], rounds(recruitment("NOT_YET", "예시학년도 후기 1차", 20, 27))),
    graduateSchool("관광대학원", "예시 소개예요. 호텔관광 분야의 경영인을 양성합니다.", ["예시관광경영학과"], rounds(recruitment("UNKNOWN", "예시학년도 후기 1차", null, null))),
    graduateSchool("융합예술대학원", "예시 소개예요. 예술 인재를 양성합니다.", ["예시공연학과", "예시무용학과"], []),
    { name: "산업대학원", introduction: null, departments: [], recruitments: [], introductionUrl: null, admissionUrl: null, checkedAt: null },
  ]);
}
export function getGraduateNotices(name: string): Promise<DocumentCard[]> {
  if (testCase() === "graduate-notices-fail") return fail(503, "UNAVAILABLE", "지금은 공지를 불러오지 못했어요. 잠시 뒤 다시 시도해 주세요.");
  if (name === "산업대학원") return wait([]);
  return wait([1, 2, 3].map((n) => ({ ...doc(n, `${name} 예시 공지 ${n}`, "ACADEMIC", name, null, n * 3), id: savedId(n) })));
}

export function getCampusMap(): Promise<CampusMapData> {
  if (testCase() === "map-fail") return fail(503, "UNAVAILABLE", "지금은 건물 정보를 불러오지 못했어요.");
  const events = testCase() === "empty" ? { now: [], upcoming: [] } : campusEvents();
  const NOTICES = testCase() === "empty" ? [] : ALL_NOTICES;
  const count = (list: CampusEvent[], name: string) => list.filter((e) => isAt(e, name)).length;
  return wait({
    boundary: [],
    buildings: ROWS.map((b, i) => ({
      id: uuid(1, i), ...shapeRow(b),
      now: count(events.now, b.name), upcoming: count(events.upcoming, b.name), notices: NOTICES.filter((x) => x[3] === b.name).length, mine: false,
      ...(testCase() === "relief" && RELIEF[b.name] ? RELIEF[b.name](b.footprint) : {}),
    })),
    events,
  });
}
export function getBuilding(id: string): Promise<BuildingDetail> {
  const i = ROWS.findIndex((_, k) => uuid(1, k) === id);
  if (i < 0 || testCase() === "gone") return fail(404, "BUILDING_NOT_FOUND", "이 건물을 찾지 못했어요. 지도를 다시 불러와 주세요.");
  const { name, floors } = ROWS[i], events = campusEvents(), NOTICES = ALL_NOTICES;
  return wait({
    id, name: name || null, floors: floors > 0 ? floors : null,
    now: events.now.filter((e) => isAt(e, name)), upcoming: events.upcoming.filter((e) => isAt(e, name)),
    // 학생식당 공지는 저장한 공지 5번과 같은 문서다
    notices: NOTICES.filter((x) => x[3] === name).map(([n, title, category]) => ({ ...doc(n, title, category, "총무처", null), id: n === 5 ? savedId(5) : uuid(2, n), saved: n === 5 && signedIn() })),
  });
}
function localIso(d: Date): string {
  return `${day(Math.round((new Date(d).setHours(0, 0, 0, 0) - new Date().setHours(0, 0, 0, 0)) / 86_400_000))}T${String(d.getHours()).padStart(2, "0")}:${String(d.getMinutes()).padStart(2, "0")}`;
}

const ctx: Ctx = { day, isSaved: (id, fallback) => saveChanges.get(id) ?? fallback, ref };
const isFresh = (me: Me) => me.name === "테스트학생1"; // 방금 가입한 학생: 저장하거나 열어 본 것이 없다
// 지금 신청할 수 있는 글은 고정 응답이 아니라 수집기(npm run collect)가 만든 실제 자료다. 아직 돌리지 않았으면 비어 있다
async function readCollected(): Promise<CollectedNotice[]> {
  try {
    const r = await fetch("/open.json", { cache: "no-cache" });
    return r.ok ? (await r.json()).rows : [];
  } catch (e) {
    console.error("지금 신청할 수 있는 글을 읽지 못함", e);
    return [];
  }
}
const readOpen = async () => openNow(await readCollected(), day(0), readMe()?.major);
export async function getOpenPage(page: number, size: number, category: string | null): Promise<OpenPage> {
  const rows = (await readOpen()).filter((r) => !category || r.category === category);
  return wait({ rows: rows.slice(page * size, (page + 1) * size), total: rows.length });
}
const UPCOMING: UpcomingNotice[] = [
  { id: "00000000-0000-4000-8000-0000000000a1", name: "조기졸업 신청 안내", source: "학사공지", url: "https://www.sejong.ac.kr/kor/intro/notice3.do", postedDates: ["2026-01-19", "2025-01-21", "2024-01-29"] },
  { id: "00000000-0000-4000-8000-0000000000a2", name: "수강신청 안내", source: "학사공지", url: "https://www.sejong.ac.kr/kor/intro/notice3.do", postedDates: ["2026-02-03", "2025-02-05", "2024-02-06"] },
];
export async function getHome(): Promise<HomeData> {
  const me = readMe(), rows = await readOpen();
  const open = { rows: rows.slice(0, 6), total: rows.length, categories: INTERESTS.map(({ code }) => ({ category: code, count: rows.filter((r) => r.category === code).length })) };
  // 로그인 전에는 오늘 마감하는 공지 전체를 개인 값 없이 준다. 추천과 내 지식은 비어 있다
  if (!me) return wait({ open, upcoming: UPCOMING, closingToday: closingToday(null, ctx), recommended: [], eligibleNow: 0, knowledge: { groups: [], saved: 0, closingThisWeek: 0 }, unlocks: unlocks() });
  const fresh = isFresh(me), mine = activity(me, ctx, fresh);
  return wait({ open, upcoming: UPCOMING, closingToday: fresh ? [] : closingToday(me, ctx), recommended: recommended(me, ctx), eligibleNow: mine.eligibleNow, knowledge: { groups: knowledge(me, ctx, fresh), saved: mine.saved, closingThisWeek: mine.closingThisWeek }, unlocks: unlocks() });
}
export function getNotice(id: string): Promise<NoticeDetail> {
  if (!/^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/.test(id)) return fail(400, "INVALID_ID", "공지를 찾지 못했어요.");
  const found = noticeDetail(id, readMe(), ctx);
  return found ? wait(found) : fail(404, "DOCUMENT_NOT_FOUND", "공지를 찾지 못했어요.");
}
export function getActivity(): Promise<Activity> {
  const me = readMe();
  return me ? wait(activity(me, ctx, isFresh(me))) : fail(401, "LOGIN_REQUIRED", "로그인한 뒤에 다시 시도해 주세요.");
}

export function getRecommended(): Promise<Recommended[]> {
  const me = readMe();
  return me ? wait(recommended(me, ctx)) : fail(401, "LOGIN_REQUIRED", "로그인한 뒤에 다시 시도해 주세요.");
}
export function postView(documentId: string): Promise<void> { void documentId; return wait(undefined); }

// 질문에 든 낱말로 대본을 고른다(계획 3의 로컬 가짜 모델과 같은 낱말): 못찾음, 만료, 꺾쇠. 여기에 장애(첫 번만 503), 크레딧, 예산을 더했다.
const src = (n: number, documentId: string, title: string, category: string, status: SearchSource["status"] = "CURRENT"): SearchSource =>
  ({ sid: `S${n}`, documentId, title, url: `https://example.com/notice/${documentId.slice(-4)}`, status, category, description: null });
const SCRIPTS: Record<string, Pick<SearchResponse, "sentences" | "nextAction" | "sources" | "steps">> = {
  "교환학생 신청 언제까지야": {
    steps: [{ label: "뜻으로 찾기", count: 3 }, { label: "글자로 찾기", count: 2 }, { label: "학사일정 조회", count: 1 }],
    sentences: [
      { text: "2027학년도 1학기 교환학생 신청은 12월 24일 목요일 17시까지예요.", sources: ["S1"] },
      { text: "신청은 국제교류센터 누리집에서 온라인으로 하고, 어학 성적표와 수학계획서를 함께 올려야 해요.", sources: ["S1", "S2"] },
      { text: "지난 학기 선발에서는 토플 80점 이상을 요구했어요. 지난 공지의 기준이라 이번 학기에는 다를 수 있어요.", sources: ["S3"] },
    ],
    nextAction: "어학 성적표의 유효기간을 확인하고, 12월 24일 17시 전에 온라인 신청서를 내세요.",
    sources: [src(1, uuid(3, 1), "2027-1학기 교환학생 선발 안내", "EXCHANGE"), src(2, savedId(4), "교환학생 지원 서류 작성 요령", "EXCHANGE"), src(3, uuid(3, 3), "2026-2학기 교환학생 선발 안내", "EXCHANGE", "EXPIRED")],
  },
  "이번 주에 마감하는 장학금 알려줘": {
    steps: [{ label: "뜻으로 찾기", count: 4 }, { label: "학사일정 조회", count: 1 }],
    sentences: [
      { text: "이번 주에 마감하는 장학금은 두 가지예요.", sources: ["S1", "S2"] },
      { text: "국가장학금 2차 신청은 오늘 18시에 마감해요.", sources: ["S1"] },
      { text: "대양 성적우수 장학금은 12월 25일 금요일까지 학과 사무실에 서류를 내요.", sources: ["S2"] },
    ],
    nextAction: "국가장학금은 한국장학재단 누리집에서 오늘 18시 전에 신청을 끝내세요.",
    sources: [src(1, savedId(1), "2027-1학기 국가장학금 2차 신청 안내", "SCHOLARSHIP"), src(2, uuid(3, 5), "대양 성적우수 장학금 선발 공고", "SCHOLARSHIP")],
  },
  "클라우드 연구하는 교수님 알려줘": {
    steps: [{ label: "찾은 자료", count: 5 }, { label: "답에 쓴 자료", count: 1 }],
    sentences: [{ text: "홍길동 교수님이 클라우드 컴퓨팅과 분산 파일시스템을 연구해요. 연구실은 대양AI센터 센0101호예요.", sources: ["S1"] }],
    nextAction: "교수진 페이지에서 연락처를 확인하고 면담을 요청해 보세요.",
    sources: [{ sid: "S1", documentId: null, category: null, title: "홍길동 교수", url: "https://example.com/professor", status: "CURRENT", description: "컴퓨터공학과 · 대양AI센터 센0101" }],
  },
};
const one = (title: string, status: SearchSource["status"] = "CURRENT"): (typeof SCRIPTS)[string] => ({
  steps: [{ label: "글자로 찾기", count: 1 }],
  sentences: [{ text: "신청은 12월 24일 17시까지 받아요.", sources: ["S1"] }],
  nextAction: "", sources: [src(1, uuid(3, 9), title, "GENERAL", status)],
});
// 고정 응답은 지난 질문을 남기지 않는다
export const getSearchHistory = (): Promise<PastQuestion[]> => wait([]);
export function search(question: string): Promise<SearchResponse> {
  const q = question.trim(), slow = <T,>(value: T) => new Promise<T>((r) => setTimeout(() => r(value), 700));
  if (q.length < 1 || q.length > 300) return fail(400, "INVALID_QUESTION", "질문을 1자 이상 300자 이하로 적어 주세요.");
  if (q.includes("장애") && outage) { outage = false; return fail(503, "AI_UNAVAILABLE", "지금은 답을 만들지 못했어요. 잠시 뒤 다시 시도해 주세요."); }
  const none = { sentences: [], nextAction: "", sources: [], steps: [], searched: [] };
  const list = SCRIPTS["이번 주에 마감하는 장학금 알려줘"].sources;
  // 크레딧이 모자라거나 예산이 떨어지면 답 없이 공지 목록만 준다. 크레딧은 쓰지 않는다
  if (q.includes("크레딧") || remaining <= 0) return slow({ ...none, status: "LIST_ONLY", listReason: "DAILY_LIMIT", sources: q.includes("없음") ? [] : list, remainingToday: 0, credit: 0 });
  if (q.includes("예산")) return slow({ ...none, status: "LIST_ONLY", listReason: "BUDGET", sources: list, remainingToday: remaining, freeQuestions: 0, credit: remaining });
  remaining -= 1;
  if (q.includes("못찾음")) return slow({ ...none, status: "NOT_FOUND", searched: ["뜻으로 찾기", "글자로 찾기"], remainingToday: remaining, freeQuestions: 0, credit: remaining });
  const script = SCRIPTS[q] ?? (q.includes("만료") ? one("지난 학기 마감 안내", "EXPIRED") : q.includes("꺾쇠") ? one("<b>공지</b>") : one("마감 안내"));
  return slow({ ...script, status: "ANSWERED", searched: [], remainingToday: remaining, freeQuestions: 0, credit: remaining });
}

export * from "./mock-admin";
