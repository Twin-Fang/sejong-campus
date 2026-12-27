"use client";

import { useEffect, useRef, useState, type KeyboardEvent } from "react";
import { Icon } from "@/components/Icon";
import type { TodoCount } from "@/lib/api";
import { addDays, addMonths, fullDayName, monthName, weekOf, weeksOf, WEEKDAYS } from "@/lib/todo";
import s from "./todo.module.css";

const STEPS: Record<string, number> = { ArrowLeft: -1, ArrowRight: 1, ArrowUp: -7, ArrowDown: 7 };

/** 지난 날은 한 수, 오늘부터는 "한 수/전체" */
const countLabel = (day: string, today: string, count?: TodoCount) => (!count?.total ? "" : day < today ? (count.done ? `${count.done}개` : "") : `${count.done}/${count.total}`);
const spoken = (day: string, today: string, count?: TodoCount) => `${fullDayName(day)}${day === today ? ", 오늘" : ""}${count?.total ? `, ${count.total}개 가운데 ${count.done}개 했어요` : ""}`;

/** 날짜 고르기. 넓은 화면은 늘 한 달이고, 휴대폰은 고른 날이 든 한 주에서 한 달로 펼친다. 화살표는 보이는 만큼(한 주나 한 달) 옮긴다. */
export function TodoCalendar({ day, today, counts, wide, onPick }: { day: string; today: string; counts: Record<string, TodoCount>; wide: boolean; onPick: (day: string) => void }) {
  const [open, setOpen] = useState(false), monthly = wide || open, unit = monthly ? "달" : "주";
  const grid = useRef<HTMLDivElement>(null), byKey = useRef(false);
  useEffect(() => {
    if (!byKey.current) return;
    byKey.current = false;
    grid.current?.querySelector<HTMLElement>("[aria-pressed=true]")?.focus();
  }, [day]);
  const month = day.slice(0, 7), weeks = monthly ? weeksOf(day) : [weekOf(day)];
  const done = Object.values(counts).reduce((sum, it) => (it.date.startsWith(month) ? sum + it.done : sum), 0);
  const move = (by: number) => onPick(monthly ? addMonths(day, by) : addDays(day, by * 7));
  function onKeyDown(e: KeyboardEvent) {
    const step = STEPS[e.key];
    if (!step) return;
    e.preventDefault();
    byKey.current = true;
    onPick(addDays(day, step));
  }
  return (
    <section className={s.calendar} aria-label="날짜 고르기">
      <div className={s.head}>
        <h2 aria-live="polite">{monthName(day, today)}</h2>
        {done ? <small>{month === today.slice(0, 7) ? "이번 달에" : "이 달에"} {done}개를 했어요</small> : null}
        <span>
          {day === today ? null : <button type="button" className={s.today} onClick={() => onPick(today)}>오늘로</button>}
          <button type="button" className={s.icon} aria-label={`이전 ${unit}`} onClick={() => move(-1)}><Icon name="left" size={22} /></button>
          <button type="button" className={s.icon} aria-label={`다음 ${unit}`} onClick={() => move(1)}><Icon name="next" size={22} /></button>
        </span>
      </div>
      <div className={s.names} aria-hidden="true">{WEEKDAYS.map((it) => <span key={it.value}>{it.label}</span>)}</div>
      <div ref={grid} className={s.days} role="group" aria-label={monthly ? "한 달" : "한 주"} data-week={monthly ? undefined : ""} onKeyDown={onKeyDown}>
        {weeks.flat().map((it) => (monthly && !it.startsWith(month) ? <span key={it} /> : (
          <button key={it} type="button" aria-pressed={it === day} aria-current={it === today ? "date" : undefined} aria-label={spoken(it, today, counts[it])} tabIndex={it === day ? 0 : -1} onClick={() => onPick(it)}>
            <b>{Number(it.slice(8))}</b><small>{countLabel(it, today, counts[it])}</small>
          </button>
        )))}
      </div>
      {wide ? null : <button type="button" className={s.fold} aria-expanded={open} aria-label={open ? "한 주만 보기" : "한 달 보기"} onClick={() => setOpen(!open)}><Icon name="down" size={22} /></button>}
    </section>
  );
}
