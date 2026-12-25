// 시간표에서 다음 수업을 고른다. 방학인지는 학사일정(lib/schedule.ts)의 "방학 시작"과 "학기 개강"으로 안다.
import type { Academic, CurrentCourse, Term, Timetable, Timetables } from "./api";
import { localDate } from "./saves";
import type { ScheduleRow } from "./schedule";

/** 서버가 주는 학기 가운데 앞의 둘(다음 학기, 이번 학기)만 새로 짤 수 있다. 그 뒤는 시간표가 남아 있는 지난 학기다 */
export const OPEN_TERMS = 2;

const sameTerm = (a: Timetable, b: Timetable) => a.year === b.year && a.termCode === b.termCode;

/** 고른 시간표를 그 학기의 대표로 바꾼 목록 */
export function withMain(all: Timetable[], id: string): Timetable[] {
  const picked = all.find((it) => it.id === id);
  return picked ? all.map((it) => (sameTerm(it, picked) ? { ...it, main: it.id === id } : it)) : all;
}

/** 시간표를 지운 목록. 대표를 지우면 서버처럼 그 학기에 처음 만든 시간표가 대표가 된다 */
export function withoutTimetable(all: Timetable[], id: string): Timetable[] {
  const removed = all.find((it) => it.id === id), left = all.filter((it) => it.id !== id);
  const next = removed?.main ? left.find((it) => sameTerm(it, removed)) : undefined;
  return next ? withMain(left, next.id) : left;
}

export type ThisTerm = { term: Term; courses: (Pick<CurrentCourse, "name" | "credits"> & { slots: { day: string; start: string; end: string; room: string | null }[] })[] };
/** 이번 학기에 보여 줄 시간표. 대표 시간표에 강의가 있으면 그것이고, 없으면 학교에서 받은 것이다. 앱과 수업 알림도 대표를 따른다. 둘 다 없으면 null. */
export function thisTerm({ terms, timetables }: Timetables, school: Academic["result"]): ThisTerm | null {
  const term = terms[OPEN_TERMS - 1];
  const main = timetables.find((it) => it.main && it.year === term.year && it.termCode === term.code);
  if (main?.lectures.length) return { term, courses: main.lectures.map(({ name, credits, slots, room }) => ({ name, credits, slots: slots.map((slot) => ({ ...slot, room: room || null })) })) };
  return school && { term: school.currentTerm, courses: school.currentCourses };
}

/** 지금 수업하는 학기인지. 다음 학기 시간표에 오늘을 표시하면 헷갈린다 */
export const isRunning = (term: { year: number; code: string }, now = new Date()) =>
  term.year === now.getFullYear() && (term.code === "10" ? now.getMonth() >= 2 && now.getMonth() <= 5 : now.getMonth() >= 8);

export type Lesson = { name: string; day: string; start: string; end: string; room: string | null };
export type NextClass = { label: string; lesson: Lesson; today: Lesson[] };

/** "10:30"을 10.5로 */
export const hours = (time: string) => { const [h, m] = time.split(":").map(Number); return h + m / 60; };
/** 오후 2시 30분을 14.5로 */
export const clock = (now: Date) => now.getHours() + now.getMinutes() / 60;
export const DAYS = "일월화수목금토";

/** 오늘까지 있었던 방학 시작과 개강 가운데 나중 것이 방학 시작이면 방학이다. 일정을 못 받았으면 학기 중으로 본다. */
export function onVacation(rows: readonly ScheduleRow[], now: Date): boolean {
  const today = localDate(now);
  const last = rows.filter((r) => r.from <= today && /방학 시작|학기 개강/.test(r.title)).sort((a, b) => a.from.localeCompare(b.from)).at(-1);
  return last?.title.includes("방학 시작") ?? false;
}

/** 지금 듣거나 곧 들을 수업. 오늘 남은 수업이 없으면 다음 수업이 있는 날의 첫 수업이다. 시간이 정해진 강의가 없으면 null. */
export function nextClass(courses: ThisTerm["courses"], now: Date): NextClass | null {
  const lessons = courses.flatMap((c) => c.slots.map(({ day, start, end, room }) => ({ name: c.name, day, start, end, room })));
  const on = (offset: number) => lessons.filter((it) => it.day === DAYS[(now.getDay() + offset) % 7]).sort((a, b) => hours(a.start) - hours(b.start));
  const today = on(0), left = today.find((it) => hours(it.end) > clock(now));
  if (left) return { label: hours(left.start) <= clock(now) ? "지금 수업 중이에요" : "다음 수업", lesson: left, today };
  // 한 주에 한 번뿐인 수업이 오늘 끝났으면 다음 주 같은 요일이라 7까지 본다
  const later = [1, 2, 3, 4, 5, 6, 7].map(on).find((list) => list.length);
  return later ? { label: today.length ? "오늘 수업이 끝났어요" : "오늘은 수업이 없어요", lesson: later[0], today } : null;
}

type Timed = { key: string; courseNumber: string; name: string; slots: { day: string; start: string; end: string }[] };
/** 넣으려는 강의와 함께 들을 수 없는 강의와 그 이유. 없으면 null이다. 서버도 같은 기준으로 막는다. */
export function conflictOf(lecture: Timed, others: readonly Timed[]): string | null {
  const same = others.find((it) => it.key !== lecture.key && it.courseNumber === lecture.courseNumber);
  if (same) return "이미 넣은 과목이에요";
  const overlap = others.find((it) => it.key !== lecture.key && it.slots.some((a) => lecture.slots.some((b) => a.day === b.day && a.start < b.end && b.start < a.end)));
  return overlap ? `${overlap.name} 시간과 겹쳐요` : null;
}

/** 월수 09:00~10:30처럼 시간이 같은 요일을 묶는다 */
export function timeText(slots: readonly { day: string; start: string; end: string }[]): string {
  const days = new Map<string, string>();
  for (const { day, start, end } of slots) days.set(`${start}~${end}`, (days.get(`${start}~${end}`) ?? "") + day);
  return [...days].map(([time, day]) => `${day} ${time}`).join(", ") || "시간 미정";
}
