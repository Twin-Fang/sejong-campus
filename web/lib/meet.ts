import type { Meet, MeetInput, MeetSummary, MeetTime } from "./api";
import { md } from "./notice";
import { seoulTime } from "./when";

export const MEETS = "/meets";
export const SLOT_MINUTES = 30, DAY_MINUTES = 1440;

export const toMinute = (time: string) => Number(time.slice(0, 2)) * 60 + Number(time.slice(3));
export const toTime = (minute: number) => `${String(Math.floor(minute / 60)).padStart(2, "0")}:${String(minute % 60).padStart(2, "0")}`;
/** 지금의 서울 시각. 약속의 칸과 같은 모양이라 글자로 견준다 */
export const seoulNow = (now = Date.now()) => seoulTime(now);
const WEEKDAYS = "일월화수목금토";
export const weekday = (date: string) => WEEKDAYS[new Date(`${date}T00:00Z`).getUTCDay()];
/** "1월 4일 (월)" */
export const dayText = (date: string) => `${md(date)} (${weekday(date)})`;
/** "1월 4일 (월) 14:00 ~ 17:00" */
export const timeText = ({ date, startTime, endTime }: MeetTime) => `${dayText(date)} ${startTime} ~ ${endTime}`;
/** "1월 4일 (월) ~ 8일 (금)" */
export function datesText(dates: string[]): string {
  const first = dates[0], last = dates.at(-1)!;
  if (first === last) return dayText(first);
  return `${dayText(first)} ~ ${first.slice(0, 7) === last.slice(0, 7) ? dayText(last).replace(/^\d+월 /, "") : dayText(last)}`;
}

type Table = Pick<MeetInput, "dates" | "startTime" | "endTime">;
/** 하루의 칸이 시작하는 분 */
export function rowsOf({ startTime, endTime }: Table): number[] {
  const start = toMinute(startTime);
  return Array.from({ length: (toMinute(endTime) - start) / SLOT_MINUTES }, (_, i) => start + i * SLOT_MINUTES);
}
export const slotOf = (date: string, minute: number) => `${date}T${toTime(minute)}`;
export const slotsOf = (table: Table) => table.dates.flatMap((date) => rowsOf(table).map((minute) => slotOf(date, minute)));
/** 정하거나 고른 시간이 차지하는 칸 */
export const slotsIn = ({ date, startTime, endTime }: MeetTime) => rowsOf({ dates: [date], startTime, endTime }).map((minute) => slotOf(date, minute));
export const sameTime = (a: MeetTime, b: MeetTime) => a.date === b.date && a.startTime === b.startTime && a.endTime === b.endTime;
export const isInTable = ({ date, startTime, endTime }: MeetTime, table: Table) => table.dates.includes(date) && startTime >= table.startTime && endTime <= table.endTime;
export const countText = (count: number, total: number) => (count === total ? `${total}명 모두 돼요` : count ? `${total}명 중 ${count}명이 돼요` : "아직 되는 사람이 없어요");

/** 목록 한 줄. todo면 내가 할 일이 남은 방이라 앞의 말을 대표색으로 쓴다 */
export function rowOf(meet: MeetSummary, mine: boolean): { state: string; about: string; todo: boolean } {
  const { confirmed, dates, responded, respondedCount, participantCount, creatorName } = meet, clock = seoulNow();
  if (confirmed) {
    const at = `${dayText(confirmed.date)} ${confirmed.startTime}`;
    return `${confirmed.date}T${confirmed.endTime}` <= clock ? { state: "지난 약속이에요", about: at, todo: false } : { state: `${at}으로 정했어요`, about: `${participantCount}명 참여`, todo: false };
  }
  const about = [datesText(dates), ...(mine ? [] : [creatorName])].join(" · ");
  if (dates.at(-1)! < clock.slice(0, 10)) return { state: "고른 날짜가 지났어요", about, todo: false };
  if (!responded) return { state: "아직 내 시간을 고르기 전이에요", about, todo: true };
  return mine ? { state: `${respondedCount}명이 시간을 골랐어요`, about, todo: true } : { state: "내 시간을 골랐어요", about, todo: false };
}

export const inviteText = (meet: Pick<Meet, "name" | "invitePath">) => `'${meet.name}' 약속에 되는 시간을 골라 주세요.\n${location.origin}${meet.invitePath}`;
