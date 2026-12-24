import { hours } from "@/lib/timetable";
import s from "./TimetableGrid.module.css";

const WEEKDAYS = ["월", "화", "수", "목", "금"];
/** code와 onPick은 시간표 짜기에서만 쓴다. tone은 과목의 색 번호, isPreview는 아직 넣지 않은 강의다 */
type Course = { name: string; code?: { number: string; section: string }; tone?: number; isPreview?: boolean; onPick?: () => void; slots: { day: string; start: string; end: string; room: string | null }[] };

// 휴대폰에서는 강의 찾기가 시간표의 아래쪽을 덮으므로 들어갈 자리가 보이게 옮긴다
const reveal = (el: HTMLLIElement | null) => el?.scrollIntoView({ block: "nearest", behavior: "smooth" });

function Lesson({ course, start, end, room }: { course: Course; start: string; end: string; room: string | null }) {
  const content = (
    <>
      <b>{course.name}</b><span className={s.time}>{start}부터 {end}까지</span>
      {course.code ? <span className={s.code}><span>{course.code.number}</span> <span>{course.code.section}분반</span></span> : null}
      {room ? <small>{room}</small> : null}
    </>
  );
  return course.onPick ? <button type="button" onClick={course.onPick}>{content}</button> : content;
}

/** 요일과 시간으로 그린 시간표. 시간이 정해지지 않은 강의는 아래에 이름만 적는다. */
export function TimetableGrid({ courses }: { courses: Course[] }) {
  const lessons = courses.flatMap((course) => course.slots.map((slot) => ({ ...slot, course })));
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
                <li key={`${it.course.name}-${it.start}`} data-tone={it.course.tone} data-preview={it.course.isPreview || undefined} ref={it.course.isPreview ? reveal : undefined} style={{ top: at(hours(it.start)), height: `calc(${at(from + hours(it.end) - hours(it.start))} - 2px)` }}>
                  <Lesson {...it} />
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
