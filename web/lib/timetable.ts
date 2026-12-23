// 시간표에서 다음 수업을 고른다. 방학인지는 학사일정(public/calendar.json)의 "방학 시작"과 "학기 개강"으로 안다.
import type { CurrentCourse } from "./api";
import { localDate } from "./saves";
import type { ScheduleRow } from "./schedule";

export type Lesson = { name: string; day: string; start: string; end: string; room: string | null };
export type NextClass = { label: string; lesson: Lesson; today: Lesson[] };

/** "10:30"을 10.5로 */
export const hours = (time: string) => { const [h, m] = time.split(":").map(Number); return h + m / 60; };
const clock = (now: Date) => now.getHours() + now.getMinutes() / 60;
const DAYS = "일월화수목금토";

/** 오늘까지 있었던 방학 시작과 개강 가운데 나중 것이 방학 시작이면 방학이다. 일정을 못 받았으면 학기 중으로 본다. */
export function onVacation(rows: readonly ScheduleRow[], now: Date): boolean {
  const today = localDate(now);
  const last = rows.filter((r) => r.from <= today && /방학 시작|학기 개강/.test(r.title)).sort((a, b) => a.from.localeCompare(b.from)).at(-1);
  return last?.title.includes("방학 시작") ?? false;
}

/** 지금 듣거나 곧 들을 수업. 오늘 남은 수업이 없으면 다음 수업이 있는 날의 첫 수업이다. 시간이 정해진 강의가 없으면 null. */
export function nextClass(courses: readonly CurrentCourse[], now: Date): NextClass | null {
  const lessons = courses.flatMap((c) => c.slots.map(({ day, start, end, room }) => ({ name: c.name, day, start, end, room })));
  const on = (offset: number) => lessons.filter((it) => it.day === DAYS[(now.getDay() + offset) % 7]).sort((a, b) => hours(a.start) - hours(b.start));
  const today = on(0), left = today.find((it) => hours(it.end) > clock(now));
  if (left) return { label: hours(left.start) <= clock(now) ? "지금 수업 중이에요" : "다음 수업", lesson: left, today };
  // 한 주에 한 번뿐인 수업이 오늘 끝났으면 다음 주 같은 요일이라 7까지 본다
  const later = [1, 2, 3, 4, 5, 6, 7].map(on).find((list) => list.length);
  return later ? { label: today.length ? "오늘 수업이 끝났어요" : "오늘은 수업이 없어요", lesson: later[0], today } : null;
}
