// 내 정보의 직접 그린 아이콘과 작은 그림. 시안 me-4-can-do-v2의 것이다.
import type { Competency } from "@/lib/api";
import type { FieldKey } from "@/lib/profileFields";
import { hours, type Lesson } from "@/lib/timetable";
import s from "./me.module.css";

// 가는 선에 점 하나: [선, 점의 x, 점의 y]
const SLOT: Record<FieldKey | "grade", [string, number, number]> = {
  grade: ["M3.5 9.5 12 5.5l8.5 4L12 13.5zM7 11.5v4c1.4 1.2 3 1.8 5 1.8s3.6-.6 5-1.8v-4", 20.5, 14.5],
  gpa: ["M4 19.5h16M4.5 15 9 11l3.5 2.5 4-5", 18.2, 6],
  language: ["M5.5 5h13A1.5 1.5 0 0 1 20 6.5v8a1.5 1.5 0 0 1-1.5 1.5H11l-4 3.5V16H5.5A1.5 1.5 0 0 1 4 14.5v-8A1.5 1.5 0 0 1 5.5 5zM8 10.5h5", 16, 10.5],
  secondMajor: ["M12 7.5C10 6 7.5 5.5 5 6v11.5c2.5-.5 5 0 7 1.5 2-1.5 4.5-2 7-1.5V6c-2.5-.5-5 0-7 1.5zM12 7.5V19", 15.7, 11],
};
/** 조건 칸의 아이콘. 아직 안 넣은 칸은 점선 동그라미와 더하기다. */
export function SlotIcon({ name, empty = false }: { name: keyof typeof SLOT; empty?: boolean }) {
  const [d, x, y] = SLOT[name];
  return (
    <svg className={s.icon} viewBox="0 0 24 24" aria-hidden="true">
      {empty ? <><circle cx="12" cy="12" r="9" strokeDasharray="3.2 3.87" /><path d="M12 8.5v7M8.5 12h7" /></> : <><path d={d} /><circle className={s.dot} cx={x} cy={y} r="1.9" /></>}
    </svg>
  );
}

/** 오늘 수업의 띠. 아홉 시부터 다섯 시까지가 기본이고 수업이 그 밖이면 늘어난다. */
export function DayRail({ lessons, current, now }: { lessons: Lesson[]; current: Lesson; now: Date }) {
  const from = Math.floor(Math.min(9, ...lessons.map((it) => hours(it.start)))), to = Math.ceil(Math.max(17, ...lessons.map((it) => hours(it.end))));
  const at = (hour: number) => `${((hour - from) / (to - from)) * 100}%`, time = now.getHours() + now.getMinutes() / 60;
  return (
    <span className={s.rail} role="img" aria-label={`오늘 수업: ${lessons.map((it) => `${it.start} ${it.name}`).join(", ")}`}>
      {lessons.map((it) => (
        <span key={it.start + it.name} data-on={it === current ? "" : undefined} style={{ left: at(hours(it.start)), width: `calc(${at(from + hours(it.end) - hours(it.start))} - 2px)` }}><i>{it.name}</i><small>{it.start}</small></span>
      ))}
      {time >= from && time <= to ? <u style={{ left: at(time) }} /> : null}
    </span>
  );
}

/** 학기마다의 평점. values는 옛 학기부터다. 두 학기가 안 되면 그리지 않는다. */
export function GradeTrend({ values }: { values: number[] }) {
  if (values.length < 2) return null;
  const W = 96, H = 40, low = Math.min(2.5, ...values);
  const points = values.map((v, i) => [6 + (i * (W - 12)) / (values.length - 1), H - 6 - ((v - low) / (4.5 - low)) * (H - 12)]);
  const [x, y] = points[points.length - 1];
  return (
    <svg className={s.art} width={W} height={H} viewBox={`0 0 ${W} ${H}`} role="img" aria-label={`학기 평점 ${values.map((v) => v.toFixed(2)).join(", ")}`}>
      <path className={s.base} d={`M0 ${H - 1}H${W}`} />
      <path className={s.mine} pathLength={1} strokeWidth={3} d={`M${points.map((p) => p.join(" ")).join("L")}`} />
      <circle className={s.end} cx={x} cy={y} r={5} />
    </svg>
  );
}

/** 역량마다의 내 점수와 평균. 바깥 테두리는 가장 큰 값이다. */
export function CompetencyRadar({ result: { scores, averages } }: { result: NonNullable<Competency["result"]> }) {
  if (scores.length < 3) return null;
  const average = averages.at(0)?.values, C = 30, R = 27;
  const most = Math.max(1, ...scores.map((it) => it.mine), ...(average ? Object.values(average) : []));
  const shape = (value: (name: string, mine: number) => number) => `M${scores.map((it, i) => {
    const angle = (i / scores.length) * 2 * Math.PI - Math.PI / 2, r = 4 + ((R - 4) * value(it.name, it.mine)) / most;
    return `${(C + r * Math.cos(angle)).toFixed(1)} ${(C + r * Math.sin(angle)).toFixed(1)}`;
  }).join("L")}Z`;
  return (
    <svg className={s.art} width={60} height={60} viewBox="0 0 60 60" aria-hidden="true">
      <path className={s.base} d={shape(() => most)} />
      {average ? <path className={s.average} d={shape((name) => average[name] ?? 0)} /> : null}
      <path className={s.mine} pathLength={1} strokeWidth={2.2} d={shape((_, mine) => mine)} />
    </svg>
  );
}
