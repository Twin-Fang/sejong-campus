import { localDate } from "./saves";

const WEEKDAYS = ["일", "월", "화", "수", "목", "금", "토"];
const DAYS_AHEAD = 28;

/** 학교가 강의실을 빌려 주는 07:00부터 23:00까지 30분 간격. */
export const TIMES = Array.from({ length: 33 }, (_, i) => `${String(7 + Math.floor(i / 2)).padStart(2, "0")}:${i % 2 ? "30" : "00"}`);

/** 지도에 있는 건물 가운데 강의실을 빌려주는 곳. 학교 예약 목록에서 확인했다(2026-12-23). */
export const CLASSROOM_BUILDINGS: readonly string[] = ["집현관", "군자관", "광개토관", "이당관", "영실관", "충무관", "율곡관", "대양AI센터", "세종관"];

export type Day = { date: string; day: number; weekday: string };
const toDay = (d: Date): Day => ({ date: localDate(d), day: d.getDate(), weekday: WEEKDAYS[d.getDay()] });

/** 예약할 수 있는 날. 학교는 다음 날부터 받는다. */
export const bookableDays = (now = new Date()): Day[] =>
  Array.from({ length: DAYS_AHEAD }, (_, i) => toDay(new Date(now.getFullYear(), now.getMonth(), now.getDate() + 1 + i)));

const parse = (date: string) => { const [y, m, d] = date.split("-").map(Number); return new Date(y, m - 1, d); };
export const dayOf = (date: string): Day => toDay(parse(date));
/** 12월 28일(월) 18:00~20:00 */
export function slotLabel({ date, start, end }: { date: string; start: string; end: string }): string {
  const d = parse(date);
  return `${d.getMonth() + 1}월 ${d.getDate()}일(${WEEKDAYS[d.getDay()]}) ${start}~${end}`;
}
/** 사용허가서의 사용기간 칸에 적는 꼴: 12월 28일 18시 00분 */
export function permitTime(date: string, time: string): string {
  const d = parse(date), [h, m] = time.split(":");
  return `${d.getMonth() + 1}월 ${d.getDate()}일 ${h}시 ${m}분`;
}
export const roomLabel = (r: { building: string; room: string }) => (r.room ? `${r.building} ${r.room}호` : r.building);
