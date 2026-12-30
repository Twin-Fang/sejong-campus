// 관리자 API의 고정 응답. 로그인했는지는 sessionStorage의 표시 하나로만 둔다. 설정 값은 새로 고치면 처음으로 돌아간다.
import { PERMISSION_GROUPS, type AdminPermission } from "./adminPermissions";
import { ApiError, type AdminDashboard, type Setting, type SettingHistory } from "./api";

export const wait = <T,>(value: T) => new Promise<T>((r) => setTimeout(() => r(value), 300));
export const fail = (status: number, reason: string, message: string) => new Promise<never>((_, r) => setTimeout(() => r(new ApiError(status, reason, message)), 300));

const row = (key: string, group: string, label: string, description: string, type: Setting["type"], value: string | null, extra: Partial<Setting> = {}): Setting =>
  ({ key, group, label, description, type, value, configured: value !== null, options: [], min: null, max: null, warning: null, updatedAt: null, updatedBy: null, ...extra });
const changed = { updatedAt: "2026-12-22T18:10:00+09:00", updatedBy: "tester2" };

let settings: Setting[] = [
  row("chat.model", "AI 답변", "답변 모델", "질문에 답할 때 쓰는 Claude 모델이에요.", "TEXT", "claude-sonnet-5-6", { ...changed, options: ["claude-sonnet-5-6", "claude-opus-5-6", "claude-haiku-5-5"] }),
  row("chat.effort", "AI 답변", "답변에 들이는 노력", "높을수록 더 오래 생각하고 비용이 더 들어요.", "SELECT", "medium", { options: ["low", "medium", "high"] }),
  row("chat.prompt", "AI 답변", "답변 지침", "모든 답변 앞에 붙는 안내예요.", "LONG_TEXT", "세종대학교 공지를 근거로만 답해요. 근거가 없으면 찾지 못했다고 말해요.", changed),
  row("chat.apiKey", "AI 답변", "Claude API 키", "저장한 값은 다시 보여 주지 않아요.", "SECRET", null),
  row("chat.daily-answers", "AI 답변", "하루 전체 답변 수", "모든 학생의 답변을 더한 수예요.", "NUMBER", "2000", { min: 0, max: 1000000 }),
  row("search.topK", "검색", "질문마다 찾을 공지 조각 수", "많을수록 근거가 늘고 답이 느려져요.", "NUMBER", "8", { min: 1, max: 20 }),
  row("embed.model", "검색", "임베딩 모델", "공지를 검색할 수 있게 바꿔 주는 모델이에요.", "TEXT", "bge-m3", { warning: "모델을 바꾸면 모든 공지를 다시 임베딩해요. 끝날 때까지 검색 결과가 달라질 수 있어요." }),
  row("embed.url", "검색", "임베딩 서버 주소", "임베딩 요청을 보낼 주소예요.", "TEXT", "https://ai.example.com"),
  row("embed.apiKey", "검색", "임베딩 서버 API 키", "저장한 값은 다시 보여 주지 않아요.", "SECRET", null),
  row("dlp.enabled", "개인정보 보호", "AI DLP 켜기", "질문과 답변에 개인정보가 섞였는지 AI가 확인해요.", "BOOLEAN", "false"),
  row("dlp.model", "개인정보 보호", "AI DLP 모델", "개인정보를 확인하는 모델이에요.", "SELECT", "gemma4:e4b", { options: ["exaone-deep:2.4b", "gemma3:4b", "gemma4:e2b", "gemma4:e4b", "ministral-3:3b", "qwen3.5:2b", "qwen3:4b"] }),
  row("dlp.prompt", "개인정보 보호", "AI DLP 지침", "개인정보를 가려낼 때 붙는 안내예요.", "LONG_TEXT", "이름, 학번, 전화번호, 주소가 섞여 있는지 확인해 주세요."),
  row("credit.signup-amount", "크레딧 받기", "가입 크레딧", "학생마다 한 번만 줘요.", "NUMBER", "100", { min: 0, max: 100000 }),
  row("credit.daily-amount", "크레딧 받기", "일일 보상", "하루에 한 번, 처음 접속한 학생에게 줘요.", "NUMBER", "5", { min: 0, max: 100000 }),
  row("credit.exam-seller-amount", "크레딧 받기", "족보 판매자 적립", "자료가 팔릴 때 판매자가 받는 크레딧.", "NUMBER", "300", { min: 0, max: 100000 }),
  row("credit.exam-like-amount", "크레딧 받기", "족보 좋아요 보상", "산 학생이 좋아요를 누를 때마다 판매자에게 줘요.", "NUMBER", "5", { min: 0, max: 100000 }),
  row("credit.free-questions", "크레딧 쓰기", "하루 무료 질문 횟수", "크레딧보다 먼저 써요.", "NUMBER", "1", { min: 0, max: 100 }),
  row("credit.exam-price", "크레딧 쓰기", "족보 가격", "자료 하나를 살 때 쓰는 크레딧이에요.", "NUMBER", "500", { min: 1, max: 100000 }),
  row("credit.question-price", "크레딧 쓰기", "AI 질문 가격", "질문 한 번에 쓰는 크레딧이에요.", "NUMBER", "10", { min: 1, max: 100000 }),
  row("crawl.enabled", "공지 수집", "자동 수집", "정해 둔 주기마다 새 공지를 가져와요.", "BOOLEAN", "true"),
  row("crawl.interval-hours", "공지 수집", "수집 주기(시간)", "몇 시간마다 가져올지 정해요.", "NUMBER", "6", { min: 1, max: 24 }),
];

const ADMIN = "cg_mock_admin";
export function getAdminMe() {
  const username = sessionStorage.getItem(ADMIN);
  return username ? wait({ username, owner: true, emergency: true, permissions: PERMISSION_GROUPS.flatMap((g) => g.items.map((it) => it.key)) as AdminPermission[] }) : fail(401, "UNAUTHORIZED", "로그인해 주세요.");
}
// 아이디 wrong은 틀린 계정 화면을 보려고 둔 것이고, 비밀번호는 확인하지 않는다
export const adminLogin: (username: string, password: string) => Promise<void> = (username) => {
  if (username === "wrong") return fail(401, "WRONG_CREDENTIALS", "아이디나 비밀번호가 달라요.");
  sessionStorage.setItem(ADMIN, username);
  return wait(undefined);
};
export function adminLogout(): Promise<void> {
  sessionStorage.removeItem(ADMIN);
  return wait(undefined);
}
export const getAdminDashboard = () => wait<AdminDashboard>({
  memberCount: 42, todayMemberCount: 3, noticeCount: 1280, todayNoticeCount: 12, suspendedCount: 1, lastCollectedAt: new Date().toISOString(), workerUp: true,
  daily: Array.from({ length: 14 }, (_, i) => ({ date: new Date(Date.now() - (13 - i) * 86_400_000).toISOString().slice(0, 10), members: (i * 5) % 7, notices: (i * 11) % 17, visitors: (i * 7) % 23, questions: (i * 13) % 41 })),
});
export const getSettings = () => wait(settings);

// 되돌릴 때 쓰려고 등록 여부도 함께 둔다. 최신순이고, SECRET의 value는 여기에도 남기지 않는다
type Version = SettingHistory & { configured: boolean };
const version = (x: Setting, n: number): Version => ({ id: `${x.key}:${n}`, value: x.value, configured: x.configured, changedAt: x.updatedAt, changedBy: x.updatedBy });
const prompt = settings.find((x) => x.key === "chat.prompt")!;
const versions: Record<string, Version[]> = {
  [prompt.key]: [version(prompt, 1), version({ ...prompt, value: "공지를 근거로 답해요.", updatedAt: null, updatedBy: null }, 0)],
};

function change(old: Setting, value: string | null, configured: boolean): Promise<Setting> {
  const next: Setting = { ...old, value, configured, updatedAt: new Date().toISOString(), updatedBy: sessionStorage.getItem(ADMIN) };
  const past = versions[old.key] ?? [version(old, 0)];
  versions[old.key] = [version(next, past.length), ...past];
  settings = settings.map((x) => (x.key === old.key ? next : x));
  return wait(next);
}

export function putSetting(key: string, value: string): Promise<Setting> {
  const old = settings.find((x) => x.key === key);
  if (!old) return fail(400, "UNKNOWN_SETTING", "없는 설정이에요.");
  if (value.trim() === "") return fail(400, "INVALID_VALUE", "값을 적어 주세요.");
  if (old.type === "NUMBER" && !(Number(value) >= old.min! && Number(value) <= old.max!)) return fail(400, "INVALID_VALUE", `${old.min}부터 ${old.max} 사이로 적어 주세요.`);
  return change(old, old.type === "SECRET" ? null : value, true);
}

export const getSettingHistory = (key: string) =>
  wait((versions[key] ?? []).map(({ id, value, changedAt, changedBy }): SettingHistory => ({ id, value, changedAt, changedBy })));

export function rollbackSetting(key: string, historyId: string): Promise<Setting> {
  const old = settings.find((x) => x.key === key);
  const past = versions[key]?.find((v) => v.id === historyId);
  if (!old || !past) return fail(404, "NOT_FOUND", "없는 이력이에요.");
  return change(old, past.value, past.configured);
}
