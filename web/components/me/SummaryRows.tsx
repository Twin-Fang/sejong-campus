"use client";

import { useState, type ReactNode } from "react";
import { Icon } from "@/components/Icon";
import { Skeleton } from "@/components/Skeleton";
import type { Academic, Competency } from "@/lib/api";
import type { ScheduleRow } from "@/lib/schedule";
import { nextClass, onVacation } from "@/lib/timetable";
import { CompetencyRadar, DayRail, GradeTrend } from "./MeArt";
import s from "./me.module.css";

export type Loaded<T> = { value: T | null; failed: boolean };
const FAILED = "불러오지 못했어요";

// 주소의 #이름으로 자세한 화면을 연다. next/link는 #만 바뀌면 hashchange를 내지 않아 a를 쓴다
function Row({ to, label, value, get, art }: { to: string; label: string; value: ReactNode; get?: boolean; art?: ReactNode }) {
  return <a className={s.line} href={`#${to}`}><span><small>{label}</small><strong data-get={get ? "" : undefined}>{value}</strong></span>{art || <Icon name="arrow" size={20} />}</a>;
}

/** 아래(넓은 화면은 오른쪽): 다음 수업, 성적, 역량, 계정을 한 줄씩. 누르면 자세히 본다. */
export function SummaryRows({ academic, competency, schedule }: { academic: Loaded<Academic>; competency: Loaded<Competency>; schedule: ScheduleRow[] | null }) {
  const [now] = useState(() => new Date());
  const record = academic.value?.result, scores = competency.value?.result;
  const waiting = <Skeleton w="7em" />;
  return (
    <aside className={s.side}>
      {record && schedule ? <ClassRow record={record} schedule={schedule} now={now} /> : null}
      {record
        ? <Row to="grades" label="성적과 졸업 요건" value={`평균 ${record.summary.averageGrade?.toFixed(2) ?? "–"}`} art={<GradeTrend values={record.semesters.flatMap((it) => it.averageGrade ?? []).reverse()} />} />
        : <Row to="grades" label="성적과 시간표" get={!!academic.value} value={academic.value ? (academic.value.consented ? "성적 받기" : "동의하고 받기") : academic.failed ? FAILED : waiting} />}
      {scores
        ? <Row to="competency" label="역량 점수" value={scores.ranking ? `상위 ${scores.ranking.topPercent}%` : `${Math.round(scores.total).toLocaleString("ko-KR")}점`} art={<CompetencyRadar result={scores} />} />
        : <Row to="competency" label="역량 점수" get={competency.value?.consented === false} value={competency.value ? (competency.value.consented ? "아직 받지 못했어요" : "동의하고 받기") : competency.failed ? FAILED : waiting} />}
      <Row to="account" label="계정" value="관심 분야, 로그아웃" />
    </aside>
  );
}

function ClassRow({ record, schedule, now }: { record: NonNullable<Academic["result"]>; schedule: ScheduleRow[]; now: Date }) {
  const next = onVacation(schedule, now) ? null : nextClass(record.currentCourses, now);
  if (!next) return <Row to="time" label={onVacation(schedule, now) ? "방학이에요" : "시간표"} value={`${record.currentTerm.name} 시간표`} />;
  const { label, lesson, today } = next, isToday = today.includes(lesson);
  return (
    <a className={s.class} href="#time">
      <small>{label}</small>
      <strong>{isToday ? "" : `${lesson.day}요일 `}{lesson.start} {lesson.name} {lesson.room ? <span>{lesson.room}</span> : null}</strong>
      {isToday ? <DayRail lessons={today} current={lesson} now={now} /> : null}
    </a>
  );
}
