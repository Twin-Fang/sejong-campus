// 화면이 부르는 서버 API. 서버 응답을 화면 타입으로 바꾸는 일은 이 파일에서만 한다.
// NEXT_PUBLIC_MOCK=1이면 서버 대신 lib/mock.ts의 고정 응답을 쓴다(개발용).
import { ROWS, shapeRow } from "./buildings";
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

/** 서버가 준 오류. message는 화면에 그대로 보이는 해요체 문구다. */
export class ApiError extends Error {
  constructor(readonly status: number, readonly reason: string, message: string) { super(message); }
}

const MOCK = process.env.NEXT_PUBLIC_MOCK === "1";
// 값이 없는 운영 빌드도 배포 서버를 부른다
const BASE_URL = process.env.NEXT_PUBLIC_API_BASE_URL || (process.env.NODE_ENV === "production" ? "https://api.sejong-campus.chuseok22.com" : "http://localhost:8080");
const OFFLINE = "지금은 서버에 연결하지 못했어요. 잠시 뒤 다시 시도해 주세요.";

async function request<T = void>(method: string, path: string, body?: unknown): Promise<T> {
  let response: Response;
  try {
    response = await fetch(`${BASE_URL}${path}`, {
      method, credentials: "include",
      headers: body === undefined ? undefined : { "Content-Type": "application/json" },
      body: body === undefined ? undefined : JSON.stringify(body),
    });
  } catch {
    throw new ApiError(503, "NO_SERVER", OFFLINE);
  }
  if (!response.ok) {
    // 앞단(프록시)이 낸 오류는 JSON이 아닐 수 있다
    const error = await response.json().catch(() => null);
    throw new ApiError(response.status, error?.reason ?? "NO_SERVER", error?.message ?? OFFLINE);
  }
  const text = await response.text();
  return (text ? JSON.parse(text) : undefined) as T;
}

// 서버에 아직 없는 기능. 동기로 던지면 useEffect 안에서 화면 전체가 멈추므로 거부된 Promise로 돌려준다
const notReady = () => Promise.reject(new ApiError(501, "NOT_READY", "아직 준비 중인 기능이에요."));

/** captchaToken은 고정 응답에서만 쓴다. 서버에는 사람 확인이 없다. */
export const login = (studentId: string, password: string, captchaToken?: string) =>
  MOCK ? mock.login(studentId, password, captchaToken) : request<LoginResult>("POST", "/api/auth/login", { studentId, password });
export const signup = (ticket: string, agreed: boolean, interests: string[], careerGoal: string, profile?: Partial<Profile>) =>
  MOCK ? mock.signup(ticket, agreed, interests, careerGoal, profile) : request("POST", "/api/auth/signup", { ticket, agreed, interests, careerGoal, profile }).then(() => {});
export const logout = () => (MOCK ? mock.logout() : request("POST", "/api/auth/logout"));
export const withdraw = () => (MOCK ? mock.withdraw() : request("DELETE", "/api/me"));
/** 로그인하지 않았으면 null. */
export const getMe = (): Promise<Me | null> =>
  MOCK ? mock.getMe() : request<Me>("GET", "/api/me").catch((err) => {
    if (err instanceof ApiError && err.status === 401) return null;
    throw err;
  });
export const getSaves = (): Promise<SaveCard[]> => (MOCK ? mock.getSaves() : notReady());
export const putSave = (documentId: string): Promise<void> => (MOCK ? mock.putSave(documentId) : notReady());
export const deleteSave = (documentId: string): Promise<void> => (MOCK ? mock.deleteSave(documentId) : notReady());
// 서버는 행사와 건물별 공지만 준다. 건물 모양은 lib/buildings.ts의 고정 자료이고 건물 이름으로 잇는다(id도 이름이다)
type ServerEvent = { notice: DocumentCard; buildings: string[]; start: string; end: string | null; timeKnown: boolean };
const buildingRef = (name: string): BuildingRef => ({ id: name, name });
const buildingNotices = (name: string) => request<DocumentCard[]>("GET", `/api/campus/buildings/${encodeURIComponent(name)}/notices`);
// 진행 중과 다가오는 행사를 서울의 지금 시각으로 가른다. 날짜만 있는 시작일은 그날 0시부터 진행 중이다
async function campusEvents(): Promise<CampusMapData["events"]> {
  const [rows, me] = await Promise.all([request<ServerEvent[]>("GET", "/api/campus/events"), getMe()]);
  const known = new Set(ROWS.map((b) => b.name)), mine = new Set(me?.interests.map((i) => i.code));
  // 캠퍼스 건물을 찾지 못한 행사는 지도에 넣지 않는다
  const events = rows.flatMap(({ notice, buildings, ...when }) => {
    const [building, ...alsoAt] = buildings.filter((n) => known.has(n)).map(buildingRef);
    return building ? [{ ...notice, ...when, building, alsoAt, mine: mine.has(notice.category) }] : [];
  });
  const now = new Date().toLocaleString("sv-SE", { timeZone: "Asia/Seoul" }).replace(" ", "T").slice(0, 16);
  return { now: events.filter((e) => e.start <= now), upcoming: events.filter((e) => e.start > now) };
}
const isAt = (e: CampusEvent, name: string) => e.building.name === name || e.alsoAt.some((b) => b.name === name);
async function loadCampusMap(): Promise<CampusMapData> {
  const [events, counts] = await Promise.all([campusEvents(), request<{ name: string; noticeCount: number }[]>("GET", "/api/campus/buildings")]);
  const all = [...events.now, ...events.upcoming], notices = new Map(counts.map((c) => [c.name, c.noticeCount]));
  const buildings = ROWS.map((row, i) => ({
    id: row.name || `building-${i}`, ...shapeRow(row),
    now: events.now.filter((e) => isAt(e, row.name)).length, upcoming: events.upcoming.filter((e) => isAt(e, row.name)).length,
    notices: notices.get(row.name) ?? 0, mine: all.some((e) => e.mine && isAt(e, row.name)),
  }));
  return { boundary: [], buildings, events };
}
export const getCampusMap = (): Promise<CampusMapData> => (MOCK ? mock.getCampusMap() : loadCampusMap());
export const getHome = (): Promise<HomeData> => (MOCK ? mock.getHome() : notReady());
/** 공지 상세. 로그인 없이 열리고, 로그인 전에는 판정과 저장 여부가 비어 있다. */
export const getNotice = (id: string): Promise<NoticeDetail> => (MOCK ? mock.getNotice(id) : notReady());
/** 평점, 어학 점수, 복수전공·부전공을 고친다. 고친 뒤의 내 정보를 돌려준다. */
export const saveProfile = (patch: Partial<Profile>) => (MOCK ? mock.saveProfile(patch) : request<Me>("PATCH", "/api/me/profile", patch));
export const addInterest = (code: string) => (MOCK ? mock.addInterest(code) : request<Me>("POST", "/api/me/interests", { code }));
export const getActivity = (): Promise<Activity> => (MOCK ? mock.getActivity() : notReady());
/** 질문마다 따로 보낸다. 앞 질문과 답은 싣지 않는다. */
export const search = (question: string) => (MOCK ? mock.search(question) : request<SearchResponse>("POST", "/api/search", { question }));
/** 원문을 열었다는 기록. 실패해도 링크는 열리므로 기다리지 않고 오류도 삼킨다. */
export const recordView = (documentId: string) => { void (MOCK ? mock.postView(documentId) : notReady()).catch(() => {}); };
async function loadBuilding(name: string): Promise<BuildingDetail> {
  const row = ROWS.find((b) => b.name === name);
  if (!row) throw new ApiError(404, "BUILDING_NOT_FOUND", "이 건물을 찾지 못했어요. 지도를 다시 불러와 주세요.");
  const [events, notices, saves] = await Promise.all([
    campusEvents(), buildingNotices(name),
    // 로그인 전에는 저장한 공지가 없다
    request<{ notice: DocumentCard }[]>("GET", "/api/me/saves").catch((err) => {
      if (err instanceof ApiError && err.status === 401) return [];
      throw err;
    }),
  ]);
  const saved = new Set(saves.map((s) => s.notice.id));
  return {
    id: name, name, floors: shapeRow(row).floors,
    now: events.now.filter((e) => isAt(e, name)), upcoming: events.upcoming.filter((e) => isAt(e, name)),
    notices: notices.map((n) => ({ ...n, saved: saved.has(n.id) })),
  };
}
export const getBuilding = (id: string): Promise<BuildingDetail> => (MOCK ? mock.getBuilding(id) : loadBuilding(id));
