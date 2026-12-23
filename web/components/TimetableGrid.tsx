import { hours } from "@/lib/timetable";
import s from "./TimetableGrid.module.css";

const WEEKDAYS = ["월", "화", "수", "목", "금"];
type Course = { name: string; slots: { day: string; start: string; end: string; room: string | null }[] };

/** 요일과 시간으로 그린 시간표. 시간이 정해지지 않은 강의는 아래에 이름만 적는다. */
export function TimetableGrid({ courses }: { courses: Course[] }) {
  const lessons = courses.flatMap((course) => course.slots.map((slot) => ({ ...slot, name: course.name })));
  const unscheduled = courses.filter((it) => !it.slots.length);
  const days = [...WEEKDAYS, ...["토", "일"].filter((day) => lessons.some((it) => it.day === day))];
  const from = Math.floor(Math.min(9, ...lessons.map((it) => hours(it.start))));
  const to = Math.ceil(Math.max(from + 6, ...lessons.map((it) => hours(it.end))));
  const at = (hour: number) => `${((hour - from) / (to - from)) * 100}%`;
  return (
    <>
      <div className={s.table} style={{ "--hours": to - from } as React.CSSProperties}>
        <div className={s.hours} aria-hidden="true">{Array.from({ length: to - from }, (_, i) => <span key={i} style={{ top: at(from + i) }}>{from + i}</span>)}</div>
        {days.map((day) => (
          <section key={day} aria-label={`${day}요일`}>
            <h3>{day}</h3>
            <ol>
              {lessons.filter((it) => it.day === day).sort((x, y) => hours(x.start) - hours(y.start)).map((it) => (
                <li key={`${it.name}-${it.start}`} style={{ top: at(hours(it.start)), height: `calc(${at(from + hours(it.end) - hours(it.start))} - 2px)` }}>
                  <b>{it.name}</b><span className={s.time}>{it.start}부터 {it.end}까지</span>{it.room ? <small>{it.room}</small> : null}
                </li>
              ))}
            </ol>
          </section>
        ))}
      </div>
      {unscheduled.length ? <p className={s.unscheduled}>시간이 정해지지 않은 강의: {unscheduled.map((it) => it.name).join(", ")}</p> : null}
    </>
  );
}
