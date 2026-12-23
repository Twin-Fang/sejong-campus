// 화면이 부르는 서버 API. 응답 모양은 docs/superpowers/plans의 계획 1·3·4·5 API 표와 같다. 다르면 이 파일이 맞다.
// 서버가 아직 없어서 NEXT_PUBLIC_MOCK=1이면 lib/mock.ts의 고정 응답을 쓴다. 서버가 생기면 이 갈래만 걷어 낸다.
import * as mock from "./mock";

export type Interest = { code: string; label: string };
export type Me = {
  id: string; name: string; major: string; grade: string; enrollmentStatus: string; role: "STUDENT" | "OPERATOR";
  interests: Interest[]; careerGoal: string; sessionExpiresAt: string; remainingToday: number;
} & Profile;
/** 학생이 직접 적는 값. 지원 자격을 확인할 때만 쓴다. 안 적었으면 null이고 그 조건은 "확인이 필요해요"가 된다. */
export type Profile = { gpa: number | null; language: { test: string; score: number } | null; secondMajor: { kind: "DOUBLE" | "MINOR"; department: string } | null };
export type LoginResult = { status: "LOGGED_IN" } | { status: "CONSENT_REQUIRED"; ticket: string; items: string[] };
export type SaveCard = {
  id: string; title: string; url: string; category: string; organization: string;
  status: "CURRENT" | "EXPIRED" | "GONE" | "UNCONFIRMED"; postedAt: string; applyEnd: string | null; savedAt: string;
};

export type DocumentCard = Omit<SaveCard, "savedAt">;
export type BuildingRef = { id: string; name: string };
/** start·end는 시각이 있으면 2026-12-22T14:00, 없으면 2026-12-22꼴이다. */
export type CampusEvent = DocumentCard & { building: BuildingRef; alsoAt: BuildingRef[]; start: string | null; end: string | null; timeKnown: boolean; mine: boolean };
export type BuildingDetail = { id: string; name: string | null; floors: number | null; now: CampusEvent[]; upcoming: CampusEvent[]; notices: (DocumentCard & { saved: boolean })[] };
/** 건물을 이루는 덩어리(저층부, 고층부, 탑). 높이는 건물이 놓인 땅에서 잰 미터다. roof가 있으면 그 위에 roofHeight만큼 지붕이 솟는다. */
export type BuildingPart = { polygon: [number, number][]; from: number; to: number; roof?: "pyramid" | "gable" | "hip"; roofHeight?: number };
export type CampusBuilding = { id: string; name: string | null; floors: number | null; polygon: [number, number][]; now: number; upcoming: number; notices: number; mine: boolean; no: number | null;
  /** 건물이 놓인 땅의 높이(미터). 캠퍼스에서 가장 낮은 땅이 0이다. 모르면 0 */
  base: number;
  /** 건물을 이루는 덩어리. 있으면 이것들을 그리고, 비어 있으면 polygon을 floors만큼 세운다 */
  parts: BuildingPart[] };
export type CampusMapData = { boundary: [number, number][]; buildings: CampusBuilding[]; events: { now: CampusEvent[]; upcoming: CampusEvent[] } };
export type Verdict = "ELIGIBLE" | "CHECK" | "NOT_ELIGIBLE";
export type ConditionResult = "MATCH" | "MISMATCH" | "UNKNOWN";
/** 지원 조건 하나. text는 조건을 말하는 원문 구절, evidence는 근거 문장, basis는 무엇과 견줬는지("내가 적은 평점 3.8 기준"). 로그인 전에는 result가 null이다. */
export type NoticeCondition = { field: "GRADE" | "ENROLLMENT" | "DEPARTMENT" | "DEGREE" | "GPA" | "LANGUAGE" | "OTHER"; text: string; evidence: string; result: ConditionResult | null; basis: string | null };
export type NoticeDetail = DocumentCard & {
  saved: boolean; verdict: Verdict | null; applyState: "OPEN" | "NOT_YET" | "CLOSED";
  applyStart: string | null;
  /** 마감 시각(18:00). 원문에 날짜만 있으면 null */
  applyEndTime: string | null;
  /** 행사. start·end는 CampusEvent와 같은 꼴이다 */
  event: { start: string; end: string | null; timeKnown: boolean } | null;
  place: { text: string; buildings: BuildingRef[] } | null;
  /** 프로그램마다 한 묶음. 공지에 바로 붙은 조건뿐이면 program이 null인 묶음 하나다 */
  eligibility: { program: string | null; verdict: Verdict | null; conditions: NoticeCondition[] }[];
  submissions: string[];
};
/** 내 지식의 공지 하나. short는 그래프에 적는 짧은 이름, at은 저장하거나 열어 본 시각이다. */
export type KnowledgeNotice = { id: string; title: string; short: string; kind: "SAVED" | "VIEWED"; at: string; applyEnd: string | null };
/** 내 지식의 분야 하나. chosen이 거짓이면 고르지 않았지만 자주 열어 본 분야다. */
export type KnowledgeGroup = { code: string; label: string; chosen: boolean; notices: KnowledgeNotice[] };
export type Recommended = DocumentCard & { saved: boolean; verdict: "ELIGIBLE" | "CHECK"; why: string; preview: Pick<NoticeCondition, "text" | "result">[] };
/** 지금 신청할 수 있는 글 하나. 여러 출처를 한 목록으로 모은다. source는 글이 올라온 곳, applyEnd는 원문에서 마감일을 읽지 못했으면 null, mileage는 두드림만 있다. */
export type OpenNotice = { id: string; title: string; category: string; source: string; mileage: number | null; applyStart: string | null; applyEnd: string | null; /** 학과 누리집의 글이면 그 학과들 */ departments: string[] | null; url: string };
export type HomeData = {
  /** 지금 신청할 수 있는 글. 로그인과 상관없이 같다 */
  open: OpenNotice[];
  closingToday: (DocumentCard & { saved: boolean; mine: boolean; applyEndTime: string | null })[];
  /** 나에게 맞는 공지. 점수가 높은 순으로 5건까지. 로그인 전에는 비어 있다 */
  recommended: Recommended[];
  knowledge: { groups: KnowledgeGroup[]; saved: number; closingThisWeek: number };
  /** 그 값을 넣으면 판정이 더 나오는 공지의 수 */
  unlocks: { gpa: number; language: number; secondMajor: number };
};
export type Activity = { eligibleNow: number; saved: number; closingThisWeek: number; byCategory: (KnowledgeGroup & { saved: number; viewed: number })[] };

export type SearchSource = { sid: string; documentId: string; title: string; url: string; status: SaveCard["status"]; category: string };
export type SearchResponse = {
  status: "ANSWERED" | "NOT_FOUND" | "LIST_ONLY"; listReason?: "DAILY_LIMIT" | "BUDGET";
  sentences: { text: string; sources: string[] }[]; nextAction: string; sources: SearchSource[];
  steps: { label: string; count: number }[]; searched: string[]; remainingToday: number;
};

/** 관리자 설정 하나(#49와 약속한 모양). value는 항상 문자열이고 SECRET은 항상 null이다.
 * options는 SELECT의 선택지이고, TEXT면 누르면 채워지는 추천 값이다. */
export type Setting = {
  key: string; group: string; label: string; description: string;
  type: "TEXT" | "LONG_TEXT" | "NUMBER" | "BOOLEAN" | "SELECT" | "SECRET";
  value: string | null; configured: boolean; options: string[]; min: number | null; max: number | null;
  warning: string | null; updatedAt: string | null; updatedBy: string | null;
};

/** 설정 변경 이력 하나. SECRET의 value와 처음 기본값의 changedAt, changedBy는 null이다. */
export type SettingHistory = { id: string; value: string | null; changedAt: string | null; changedBy: string | null };

/** 서버가 준 오류. message는 화면에 그대로 보이는 해요체 문구다. */
export class ApiError extends Error {
  constructor(readonly status: number, readonly reason: string, message: string) { super(message); }
}

function backend(): typeof mock {
  if (process.env.NEXT_PUBLIC_MOCK === "1") return mock;
  throw new ApiError(503, "NO_SERVER", "지금은 서버에 연결하지 못했어요. 잠시 뒤 다시 시도해 주세요.");
}

export const login = (studentId: string, password: string, captchaToken?: string) => backend().login(studentId, password, captchaToken);
export const signup = (ticket: string, agreed: boolean, interests: string[], careerGoal: string, profile?: Partial<Profile>) => backend().signup(ticket, agreed, interests, careerGoal, profile);
export const logout = () => backend().logout();
export const withdraw = () => backend().withdraw();
/** 로그인하지 않았으면 null. */
export const getMe = () => backend().getMe();
export const getSaves = () => backend().getSaves();
export const putSave = (documentId: string) => backend().putSave(documentId);
export const deleteSave = (documentId: string) => backend().deleteSave(documentId);
export const getCampusMap = () => backend().getCampusMap();
export const getHome = () => backend().getHome();
/** 공지 상세. 로그인 없이 열리고, 로그인 전에는 판정과 저장 여부가 비어 있다. */
export const getNotice = (id: string) => backend().getNotice(id);
/** 평점, 어학 점수, 복수전공·부전공을 고친다. 고친 뒤의 내 정보를 돌려준다. */
export const saveProfile = (patch: Partial<Profile>) => backend().saveProfile(patch);
export const addInterest = (code: string) => backend().addInterest(code);
export const getActivity = () => backend().getActivity();
/** 질문마다 따로 보낸다. 앞 질문과 답은 싣지 않는다. */
export const search = (question: string) => backend().search(question);
/** 원문을 열었다는 기록. 실패해도 링크는 열리므로 기다리지 않고 오류도 삼킨다. */
export const recordView = (documentId: string) => { try { void backend().postView(documentId).catch(() => {}); } catch { /* 서버가 없을 때 */ } };
export const getBuilding = (id: string) => backend().getBuilding(id);

export const getAdminMe = async () => backend().getAdminMe();
export const adminLogin = async (username: string, password: string) => backend().adminLogin(username, password);
export const adminLogout = async () => backend().adminLogout();
export const getSettings = async () => backend().getSettings();
export const putSetting = async (key: string, value: string) => backend().putSetting(key, value);
export const getSettingHistory = async (key: string) => backend().getSettingHistory(key);
export const rollbackSetting = async (key: string, historyId: string) => backend().rollbackSetting(key, historyId);
