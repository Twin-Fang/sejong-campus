"use client";

import { useEffect, useRef, useState } from "react";
import a from "@/app/(app)/account.module.css";
import { Button } from "@/components/Button";
import c from "@/components/classroom/classroom.module.css";
import type { useSchool } from "@/components/classroom/useSchool";
import { Icon } from "@/components/Icon";
import { Skeleton } from "@/components/Skeleton";
import { SectionFailed } from "@/components/state/AppStates";
import { StepBar } from "@/components/StepBar";
import type { ClassicExam } from "@/lib/api";
import { calendarOf, isOpenExam } from "@/lib/classics";
import { dayOf } from "@/lib/classrooms";
import type { PickedExam } from "./ClassicFlow";
import s from "./classics.module.css";

const WEEKDAYS = ["일", "월", "화", "수", "목", "금", "토"];
const label = (date: string) => { const { day, weekday } = dayOf(date); return `${Number(date.slice(5, 7))}월 ${day}일(${weekday})`; };

/** 시험이 있는 날과 시간 고르기. */
export function ExamPicker({ exams, picked, onPick, onBack, onNext }: { exams: ReturnType<typeof useSchool<ClassicExam[]>>; picked: PickedExam | null; onPick: (exam: PickedExam | null) => void; onBack: () => void; onNext: () => void }) {
  const [date, setDate] = useState(picked?.date ?? "");
  // 시간은 달력 아래에 나온다. 날짜를 누르면 화면 밖에 있지 않게 내린다
  const slots = useRef<HTMLElement>(null);
  useEffect(() => { if (date) slots.current?.scrollIntoView({ block: "nearest" }); }, [date, exams.loading]);
  const all = exams.data ?? [], open = new Set(all.filter(isOpenExam).map((it) => it.date)), times = all.filter((it) => it.date === date);
  return (
    <div className={a.page}>
      <button type="button" className={c.back} onClick={onBack}><Icon name="arrow" />뒤로</button>
      <StepBar step={2} total={3} />
      <h1 className={s.title}>언제 볼까요?</h1>
      {exams.error ? <SectionFailed wide message={exams.error} onRetry={exams.reload} />
        : exams.loading ? <p className={c.hint} inert><Skeleton h="280px" radius="16" /></p>
        : !open.size ? <p className={a.none}>한 달 안에 자리가 남은 시험이 없어요. 새 시험이 열리면 여기에서 예약할 수 있어요.</p> : <>
          <p className={a.sub}>색이 있는 날에 시험을 볼 수 있어요.</p>
          {calendarOf([...new Set(all.map((it) => it.date))]).map(({ month, weeks }) => (
            <table key={month} className={s.calendar}>
              <caption>{month}월</caption>
              <thead><tr>{WEEKDAYS.map((it) => <th key={it} scope="col">{it}</th>)}</tr></thead>
              <tbody>{weeks.map((week, i) => <tr key={i}>{week.map((it, j) => <td key={j}>{!it ? null : open.has(it) ? <button type="button" aria-pressed={it === date} aria-label={label(it)} onClick={() => { setDate(it); onPick(null); }}>{dayOf(it).day}</button> : dayOf(it).day}</td>)}</tr>)}</tbody>
            </table>
          ))}
          {times.length ? (
            <section className={s.times} ref={slots} aria-label={`${label(date)} 시간`}>
              <h2>{label(date)}</h2>
              <div>{times.map((it) => <button key={it.start} type="button" disabled={!isOpenExam(it)} aria-pressed={picked?.id === it.id && it.id !== null} onClick={() => { if (isOpenExam(it)) onPick(it); }}>{it.start}<small>{isOpenExam(it) ? `${it.capacity - it.applied}자리 남았어요` : it.applied >= it.capacity ? "다 찼어요" : "마감됐어요"}</small></button>)}</div>
            </section>
          ) : null}
        </>}
      {picked ? (
        <div className={c.pickBar}>
          <div aria-live="polite"><b>{label(picked.date)} {picked.start}</b><small>{picked.place}</small></div>
          <Button variant="main" onClick={onNext}>예약 내용 확인하기</Button>
        </div>
      ) : null}
    </div>
  );
}
