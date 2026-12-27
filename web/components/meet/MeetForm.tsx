"use client";

import { useState, type FormEvent } from "react";
import { useGoBack } from "@/components/BackLink";
import { Button } from "@/components/Button";
import c from "@/components/community/community.module.css";
import { Icon } from "@/components/Icon";
import { TextField } from "@/components/TextField";
import ui from "@/components/ui.module.css";
import type { MeetInput } from "@/lib/api";
import { attempt } from "@/lib/community";
import { useKept } from "@/lib/kept";
import { DAY_MINUTES, dayText, seoulNow, SLOT_MINUTES, toMinute, toTime } from "@/lib/meet";
import { toastError } from "@/lib/toast";
import s from "./meet.module.css";
import { useAskLeave } from "@/components/LeaveGuard";

const MAX_NAME = 30, MAX_DAYS = 14;
const TIMES = Array.from({ length: DAY_MINUTES / SLOT_MINUTES + 1 }, (_, i) => toTime(i * SLOT_MINUTES));

const nextMonth = (month: string, by: number) => { const [y, m] = month.split("-").map(Number); return new Date(Date.UTC(y, m - 1 + by, 1)).toISOString().slice(0, 7); };

/** 띄엄띄엄 고를 수 있는 달력. 지난 날은 고를 수 없지만, 고치기 전에 골라 둔 날(kept)은 그대로 둘 수 있다 */
function Days({ value, kept, onChange }: { value: string[]; kept: string[]; onChange: (dates: string[]) => void }) {
  const today = seoulNow().slice(0, 10), [month, setMonth] = useState((value.find((it) => it >= today) ?? today).slice(0, 7));
  const [year, number] = month.split("-").map(Number), blank = new Date(Date.UTC(year, number - 1, 1)).getUTCDay(), count = new Date(Date.UTC(year, number, 0)).getUTCDate();
  function toggle(date: string) {
    if (value.includes(date)) onChange(value.filter((it) => it !== date));
    else if (value.length >= MAX_DAYS) toastError(`날짜는 ${MAX_DAYS}일까지 고를 수 있어요.`);
    else onChange([...value, date].sort());
  }
  return (
    <section className={s.days} aria-label="날짜 고르기">
      <p className={s.label}>어떤 날이 좋아요?{value.length ? ` · ${value.length}일 골랐어요` : ""}</p>
      <div className={s.month}>
        <h2 aria-live="polite">{year}년 {number}월</h2>
        <button type="button" className={c.iconButton} aria-label="이전 달" disabled={month <= [today, ...kept].sort()[0].slice(0, 7)} onClick={() => setMonth(nextMonth(month, -1))}><Icon name="left" /></button>
        <button type="button" className={c.iconButton} aria-label="다음 달" onClick={() => setMonth(nextMonth(month, 1))}><Icon name="next" /></button>
      </div>
      <div className={s.calendar}>
        {[..."일월화수목금토"].map((it) => <span key={it} aria-hidden="true">{it}</span>)}
        {Array.from({ length: count }, (_, i) => {
          const date = `${month}-${String(i + 1).padStart(2, "0")}`;
          return <button key={date} type="button" style={i ? undefined : { gridColumnStart: blank + 1 }} aria-label={dayText(date)} aria-pressed={value.includes(date)} disabled={date < today && !kept.includes(date)} onClick={() => toggle(date)}><b>{i + 1}</b></button>;
        })}
      </div>
    </section>
  );
}

/** 약속 만들기와 고치기. 시간을 정한 뒤(nameOnly)에는 이름만 고친다 */
export function MeetForm({ title, initial, home, submit, nameOnly = false, onSubmit }: { title: string; initial: MeetInput; /** 나가면 갈 곳 */ home: string; submit: string; nameOnly?: boolean; onSubmit: (body: MeetInput) => Promise<void> }) {
  const [name, setName] = useKept("name", initial.name), [dates, setDates] = useKept("dates", initial.dates), [startTime, setStart] = useKept("start", initial.startTime), [endTime, setEnd] = useKept("end", initial.endTime);
  const [busy, setBusy] = useState(false), goBack = useGoBack(home), editing = initial.name !== "";
  const table = [dates.join(), startTime, endTime].join() !== [initial.dates.join(), initial.startTime, initial.endTime].join();
  const { ask, dialog } = useAskLeave(!busy && (name !== initial.name || table), editing ? "저장하지 않고 나갈까요?" : "만들지 않고 나갈까요?", editing ? "고친 내용이 사라져요." : "적은 이름과 고른 날짜가 사라져요.");
  const ready = name.trim() && dates.length;
  function start(time: string) {
    setStart(time);
    if (toMinute(endTime) <= toMinute(time)) setEnd(toTime(Math.min(toMinute(time) + 60, DAY_MINUTES)));
  }
  async function send(e: FormEvent) {
    e.preventDefault();
    if (busy || !ready) return;
    setBusy(true);
    if (!await attempt(() => onSubmit({ name: name.trim(), dates, startTime, endTime }))) setBusy(false);
  }
  return (
    <form className={s.page} onSubmit={(e) => void send(e)}>
      <button type="button" className={`${c.back} hit`} onClick={() => ask(goBack)}><Icon name="arrow" />뒤로</button>
      <h1>{title}</h1>
      <div className={s.form}>
        <TextField label="약속 이름" placeholder="운영체제 팀플 회의" maxLength={MAX_NAME} autoComplete="off" value={name} onChange={(e) => setName(e.target.value)} />
        {nameOnly ? <p className={s.note}>시간을 정한 뒤에는 이름만 고칠 수 있어요. 날짜와 시간은 다시 정하기를 누르면 고칠 수 있어요.</p> : (
          <>
            <Days value={dates} kept={initial.dates} onChange={setDates} />
            <fieldset className={s.hours}>
              <legend className={s.label}>몇 시부터 몇 시까지 볼까요?</legend>
              <div className={ui.field}>
                <select aria-label="시작하는 시간" value={startTime} onChange={(e) => start(e.target.value)}>{TIMES.slice(0, -1).map((it) => <option key={it}>{it}</option>)}</select>
                <span aria-hidden="true">~</span>
                <select aria-label="끝나는 시간" value={endTime} onChange={(e) => setEnd(e.target.value)}>{TIMES.filter((it) => it > startTime).map((it) => <option key={it}>{it}</option>)}</select>
              </div>
              {editing && table ? <p className={s.note}>빠진 날짜와 시간에 고른 칸은 모두 지워져요.</p> : null}
            </fieldset>
          </>
        )}
        <div className={s.dock}><Button type="submit" variant="main" disabled={busy || !ready}>{!name.trim() ? "약속 이름을 적어 주세요" : !dates.length ? "날짜를 골라 주세요" : submit}</Button></div>
      </div>
      {dialog}
    </form>
  );
}
