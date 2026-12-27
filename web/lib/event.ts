import { ApiError, applyToEvent, getEvent, type EntryEvent, type EntryResult, type EventStatus, type EventSummary, type MyEntry } from "./api";
import { dayText } from "./meet";
import { clock, daysFromToday, seoulDate } from "./when";

export const EVENTS = "/events";

/** 서버 시각에 맞춘 시계. 기기 시각은 틀릴 수 있어 앞으로 흐른 시간만 기기에서 잰다 */
export type ServerClock = { server: number; at: number; device: number };
/** 응답이 오는 데 걸린 시간은 더하지 않는다. 더하면 여는 시각보다 일찍 열려 거절될 수 있고, 더하지 않으면 그만큼만 늦다 */
export const syncClock = (serverTime: string): ServerClock => ({ server: Date.parse(serverTime), at: performance.now(), device: Date.now() });
export const nowOf = ({ server, at }: ServerClock) => server + performance.now() - at;
const DRIFT_MS = 2000;
/** 기기가 잠들면 performance.now()가 멈출 수 있다. 두 시계의 흐름이 벌어졌으면 다시 맞춰야 한다 */
export const hasDrifted = ({ at, device }: ServerClock) => Math.abs(Date.now() - device - (performance.now() - at)) > DRIFT_MS;

const TRIES = 6;
// 서버가 두 대면 시계가 조금 다를 수 있다
const EARLY_SECONDS = 0.3;
const wait = (seconds: number) => new Promise((done) => setTimeout(done, seconds * 1000));
// 화면을 다시 받으면 서버가 조건을 확인해 두는 거절
const CHECK_FIRST = new Set(["ENTRY_CHECK_REQUIRED", "PROMOTION_CHECK_REQUIRED"]);
/** 몇 초 뒤에 다시 보낼지. 다시 보내도 달라지지 않는 거절이면 null이다 */
function retryDelay({ status, reason, retryAfter }: ApiError): number | null {
  if (CHECK_FIRST.has(reason)) return 0;
  if (reason === "ENTRY_NOT_OPEN" || reason === "PROMOTION_NOT_OPEN") return EARLY_SECONDS;
  // 접속이 끊겼거나 앞단(프록시)이 낸 오류에는 Retry-After가 없다. 그때는 서버가 쓰는 값만큼 기다린다
  return status === 429 || status >= 500 ? retryAfter ?? (reason === "ENTRY_TOO_FAST" ? 10 : 1) : null;
}
/** 신청하거나 받는다. 몰려서 거절되거나 접속이 끊기면 조금씩 어긋나게 몇 번 다시 보낸다. 같은 학생이 여러 번 보내도 서버가 같은 순번을 준다 */
export async function sendWithRetry<T>(send: () => Promise<T>, recheck: () => Promise<unknown>): Promise<T> {
  for (let tries = 1, check = false; ; tries++) {
    try {
      if (check) await recheck();
      check = false;
      return await send();
    } catch (err) {
      const delay = err instanceof ApiError ? retryDelay(err) : null;
      if (delay === null || tries === TRIES) throw err;
      check ||= CHECK_FIRST.has((err as ApiError).reason);
      if (delay) await wait(delay + Math.random() * delay * tries);
    }
  }
}
export const applyWithRetry = (id: string): Promise<EntryResult> => sendWithRetry(() => applyToEvent(id), () => getEvent(id));

const isSameDay = (iso: string, now: number) => daysFromToday(iso, now) === 0;
/** "오늘 18:00", "내일 12:00", "1월 5일 (화) 18:00" */
export const atText = (iso: string, now: number) => `${["오늘", "내일"][daysFromToday(iso, now)] ?? dayText(seoulDate(iso))} ${clock(iso)}`;
/** 오늘이면 "18:00", 아니면 atText와 같다 */
export const shortAt = (iso: string, now: number) => (isSameDay(iso, now) ? clock(iso) : atText(iso, now));
/** "12월 28일 (월) 18:30 ~ 20:00" */
export const receiveText = ({ receiveStartsAt: from, receiveEndsAt: to }: Pick<EventSummary, "receiveStartsAt" | "receiveEndsAt">, now: number) =>
  `${atText(from, now)} ~ ${seoulDate(from) === seoulDate(to) ? clock(to) : atText(to, now)}`;
/** "00:04:12", "3일 02:11:05" */
export function leftText(ms: number): string {
  const seconds = Math.max(0, Math.ceil(ms / 1000)), days = Math.floor(seconds / 86400);
  const parts = [Math.floor(seconds / 3600) % 24, Math.floor(seconds / 60) % 60, seconds % 60].map((it) => String(it).padStart(2, "0")).join(":");
  return days ? `${days}일 ${parts}` : parts;
}
export const people = (count: number) => `${count.toLocaleString("ko-KR")}명`;

const ENTRY_LABEL: Record<MyEntry["state"], string> = {
  APPLIED: "결과를 기다리고 있어요", WAITING: "", WON: "당첨됐어요", RECEIVED: "받았어요", CANCELED: "신청을 취소했어요", MISSED: "다음 순번에게 넘어갔어요", EXCLUDED: "이번에는 받을 수 없어요",
};
type Row = { state: string; about: string; /** 지금 할 일이 있어 앞의 말을 대표색으로 쓴다 */ hot: boolean };
/** 학생이 보는 목록 한 줄 */
export function rowOf(event: EventSummary, now: number): Row {
  const { entry, canceled, hostName, methodLabel, capacity, place, opensAt, closesAt, receiveStartsAt, receiveEndsAt } = event, ended = Date.parse(receiveEndsAt) <= now;
  if (entry || canceled || ended) {
    const state = canceled ? "취소된 행사예요" : !entry || (ended && entry.state !== "RECEIVED") ? "끝난 행사예요" : entry.state === "WAITING" ? `다음 순번 ${entry.waitingOrder}번째예요` : ENTRY_LABEL[entry.state];
    return { state, about: `${atText(receiveStartsAt, now)} · ${place}`, hot: !canceled && !ended && entry?.state === "WON" };
  }
  const opened = Date.parse(opensAt) <= now;
  return { state: opened ? `${atText(closesAt, now)}까지 신청받아요` : `${atText(opensAt, now)}에 열려요`, about: `${hostName} · ${methodLabel} ${people(capacity)}`, hot: opened || isSameDay(opensAt, now) };
}
/** 운영진과 관리자가 보는 행사의 지금 상태 */
export function stageOf({ canceled, opensAt, closesAt, receiveStartsAt, receiveEndsAt }: EventStatus["event"], now: number): string {
  if (canceled) return "취소된 행사예요";
  if (Date.parse(receiveEndsAt) <= now) return "끝난 행사예요";
  if (Date.parse(opensAt) > now) return `${atText(opensAt, now)}에 열려요`;
  if (Date.parse(receiveStartsAt) <= now) return `나눠 주고 있어요 · ${shortAt(receiveEndsAt, now)}까지`;
  return Date.parse(closesAt) > now ? `신청받고 있어요 · ${shortAt(closesAt, now)}까지` : `신청을 마감했어요 · ${atText(receiveStartsAt, now)}부터 나눠 줘요`;
}

/** 서버가 새 방식을 더해도 고를 수 있게, 모르는 방식은 언제 정하는지만 말한다 */
export const methodNote = (code: string, immediate: boolean) =>
  ({ FIRST_COME: "먼저 누른 순서로", LOTTERY: "신청받은 뒤 뽑기" })[code] ?? (immediate ? "신청하면 바로 정하기" : "마감한 뒤 정하기");
/** "재학생", "재학생과 휴학생 · 컴퓨터공학과, 경영학부" */
export const audienceText = ({ leaveAllowed, departments }: Pick<EntryEvent, "leaveAllowed" | "departments">) =>
  [leaveAllowed ? "재학생과 휴학생" : "재학생", departments.join(", ")].filter(Boolean).join(" · ");
