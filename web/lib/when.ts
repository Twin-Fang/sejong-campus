import { daysLeft, md } from "./notice";

/** 서울 시각. "2026-12-25T18:30"이라 날짜와 시간 입력칸의 값으로도 쓴다 */
export const seoulTime = (iso: string | number) => new Date(iso).toLocaleString("sv-SE", { timeZone: "Asia/Seoul" }).replace(" ", "T").slice(0, 16);
/** 서울 날짜. 세계 표준시로 오는 createdAt은 글자를 잘라 쓰면 오전 9시 전이 하루 전이 된다 */
export const seoulDate = (iso: string) => new Date(iso).toLocaleDateString("sv-SE", { timeZone: "Asia/Seoul" });
export const clock = (iso: string) => seoulTime(iso).slice(11);
export const daysFromToday = (iso: string, now = Date.now()) => daysLeft(seoulTime(iso), seoulTime(now).slice(0, 10));
export const isToday = (iso: string) => daysFromToday(iso) === 0;
const NAMES: Record<number, string | undefined> = { [-1]: "어제", 0: "오늘", 1: "내일" };
/** "어제", "오늘", "내일", "12월 28일" */
export const dayLabel = (iso: string) => NAMES[daysFromToday(iso)] ?? md(seoulTime(iso));
/** "12월 25일 금요일" */
export const fullDay = (iso: string) => new Intl.DateTimeFormat("ko-KR", { timeZone: "Asia/Seoul", month: "long", day: "numeric", weekday: "long" }).format(new Date(iso));
/** "오늘 09:30", "12월 23일 18:00" */
export const whenLabel = (iso: string) => `${dayLabel(iso)} ${clock(iso)}`;
