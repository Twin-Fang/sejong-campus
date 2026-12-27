// 할 일의 날짜와 반복. 날짜는 YYYY-MM-DD 글자로 다루고, 시간대에 밀리지 않게 세계 표준시로 센다.
import type { Weekday } from "./api";
import { md } from "./notice";
import { seoulTime } from "./when";

export const TODOS = "/todos";
export const MAX_CONTENT = 100;
/** 일요일부터. 달력의 줄 순서다 */
export const WEEKDAYS: { value: Weekday; label: string }[] = [
  { value: "SUNDAY", label: "일" }, { value: "MONDAY", label: "월" }, { value: "TUESDAY", label: "화" }, { value: "WEDNESDAY", label: "수" },
  { value: "THURSDAY", label: "목" }, { value: "FRIDAY", label: "금" }, { value: "SATURDAY", label: "토" },
];
export const EVERY_DAY = WEEKDAYS.map((it) => it.value);

const DAY_MS = 86_400_000;
const at = (day: string) => new Date(`${day}T00:00:00Z`);
const toDay = (time: number) => new Date(time).toISOString().slice(0, 10);

export const seoulToday = () => seoulTime(Date.now()).slice(0, 10);
/** 주소에서 온 날짜가 진짜 날짜이고 서버가 받는 해인지 */
export const isDay = (text: string | null): text is string => /^20\d{2}-\d{2}-\d{2}$/.test(text ?? "") && !Number.isNaN(at(text!).getTime()) && toDay(at(text!).getTime()) === text;
export const addDays = (day: string, count: number) => toDay(at(day).getTime() + count * DAY_MS);
/** 옮겨 간 달에 그 날이 없으면 마지막 날이다 */
export function addMonths(day: string, count: number): string {
  const first = at(`${day.slice(0, 7)}-01`);
  first.setUTCMonth(first.getUTCMonth() + count);
  const month = toDay(first.getTime()).slice(0, 7);
  first.setUTCMonth(first.getUTCMonth() + 1, 0);
  return `${month}-${String(Math.min(Number(day.slice(8)), first.getUTCDate())).padStart(2, "0")}`;
}
export const weekday = (day: string) => WEEKDAYS[at(day).getUTCDay()];
/** 그 날이 든 주. 일요일부터 7일 */
export function weekOf(day: string): string[] {
  const sunday = addDays(day, -at(day).getUTCDay());
  return WEEKDAYS.map((_, i) => addDays(sunday, i));
}
/** 그 날이 든 달의 주들. 앞뒤 달의 날도 들어 있다 */
export function weeksOf(day: string): string[][] {
  const month = day.slice(0, 7), weeks: string[][] = [];
  for (let first = `${month}-01`; first.slice(0, 7) === month; first = addDays(weeks.at(-1)![6], 1)) weeks.push(weekOf(first));
  return weeks;
}

/** "26일 토요일" */
export const dayName = (day: string) => `${Number(day.slice(8))}일 ${weekday(day).label}요일`;
/** "12월 26일 토요일" */
export const fullDayName = (day: string) => `${md(day)} ${weekday(day).label}요일`;
/** "12월", 올해가 아니면 "2027년 1월" */
export const monthName = (day: string, today: string) => `${day.slice(0, 4) === today.slice(0, 4) ? "" : `${day.slice(0, 4)}년 `}${Number(day.slice(5, 7))}월`;

/** "매일", "월, 수, 금". 한 번만 하면 빈 글이다 */
export const repeatLabel = (days: Weekday[]) => (days.length === EVERY_DAY.length ? "매일" : WEEKDAYS.filter((it) => days.includes(it.value)).map((it) => it.label).join(", ").replace(/^(.+)$/, "$1요일마다"));
/** 저장한 할 일이 처음 보이는 날 */
export const firstDay = (date: string, days: Weekday[]) => (days.length ? weekOf(date).map((_, i) => addDays(date, i)).find((it) => days.includes(weekday(it).value))! : date);
