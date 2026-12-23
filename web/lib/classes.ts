"use client";

// 행사 시각과 이번 학기 시간표 비교. 공지 상세와 관심 지도가 같이 쓴다.
import { useEffect, useState } from "react";
import { getAcademic, type Academic, type CampusEvent } from "./api";
import { useMaybeMe } from "./me";
import { getSchedule, type ScheduleRow } from "./schedule";

type Timed = Pick<CampusEvent, "start" | "end" | "timeKnown">;
type Timetable = Pick<NonNullable<Academic["result"]>, "currentTerm" | "currentCourses">;

/** 겹치는 수업이나 수업이 없다는 글. 확실히 말할 수 없으면 null이다. */
function classNote({ start, end, timeKnown }: Timed, { currentTerm, currentCourses }: Timetable, schedule: readonly ScheduleRow[]): string | null {
  // 여러 날 열리는 행사는 날마다 몇 시에 하는지 알 수 없다
  if (!timeKnown || !start || start.length <= 10 || (end && end.slice(0, 10) !== start.slice(0, 10))) return null;
  // 끝이 시작과 같으면 끝나는 때를 모르는 것이다
  const date = start.slice(0, 10), from = start.slice(11, 16), to = end && end.length > 10 && end !== start ? end.slice(11, 16) : null;
  // 받아 둔 시간표는 그 학기의 개강일부터 방학 전날까지만 맞다
  const startOf = (title: string) => schedule.find((it) => it.from.startsWith(`${currentTerm.year}-`) && it.title.includes(title))?.from;
  const opens = startOf(`${currentTerm.name} 개강`), closes = startOf(currentTerm.code === "10" ? "하계방학 시작" : "동계방학 시작");
  if (!opens || !closes || date < opens || date >= closes) return null;
  const day = "일월화수목금토"[new Date(`${date}T00:00:00Z`).getUTCDay()];
  const clashes = currentCourses.flatMap((course) => course.slots
    .filter((it) => it.day === day && it.end > from && (to ? it.start < to : it.start <= from))
    .map((it) => `${course.name} ${it.start}~${it.end}`));
  if (clashes.length) return `수업과 겹쳐요: ${clashes.join(", ")}`;
  return to ? "이 시간에 수업이 없어요" : null;
}

/** 행사마다 내 수업과 겹치는지 알려 주는 함수. 로그인하지 않았거나 시간표가 없으면 늘 null을 돌려준다. */
export function useClassNote(): (event: Timed) => string | null {
  const signedIn = useMaybeMe() !== null;
  const [found, setFound] = useState<{ timetable: Timetable; schedule: ScheduleRow[] } | null>(null);
  useEffect(() => {
    if (!signedIn) return;
    let alive = true;
    Promise.all([getAcademic(), getSchedule(Promise.resolve([]))]).then(
      ([{ result }, schedule]) => { if (alive && result?.currentCourses.length) setFound({ timetable: result, schedule }); },
      // 덧붙이는 글이라 못 받으면 행사만 보인다
      (err) => console.error("시간표를 읽지 못함", err),
    );
    return () => { alive = false; };
  }, [signedIn]);
  return (event) => (signedIn && found ? classNote(event, found.timetable, found.schedule) : null);
}
