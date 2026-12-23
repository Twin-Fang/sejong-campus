"use client";

import { useEffect, useRef, useState } from "react";
import { Icon } from "@/components/Icon";
import { recordView } from "@/lib/api";
import { monthRows, monthsOf, type ScheduleRow } from "@/lib/schedule";
import { localDate } from "@/lib/saves";
import h from "@/app/(app)/home.module.css";
import s from "./calendar.module.css";

const day = (iso: string) => {
  const d = new Date(`${iso}T00:00:00`);
  return `${d.getMonth() + 1}월 ${d.getDate()}일 (${"일월화수목금토"[d.getDay()]})`;
};

/** 학사일정을 달마다 본다. rows는 getSchedule로 받은 것이고, 저장한 공지의 마감은 같은 목록에 책갈피로 보인다. */
export function Calendar({ rows }: { rows: ScheduleRow[] }) {
  const [picked, setPicked] = useState<string | null>(null);
  const [today] = useState(() => localDate());
  const chips = useRef<HTMLDivElement>(null);
  const months = monthsOf(rows);
  // 고르기 전에는 이번 달. 받은 범위 밖이면 가까운 끝 달
  const month = picked ?? months.findLast((m) => m <= today.slice(0, 7)) ?? months[0];
  const at = months.indexOf(month);

  useEffect(() => {
    // 고른 달 버튼을 가운데로. 화면 전체는 움직이지 않는다
    const box = chips.current, chip = box?.children[at] as HTMLElement | undefined;
    if (box && chip) box.scrollLeft = chip.offsetLeft - box.offsetLeft - (box.clientWidth - chip.offsetWidth) / 2;
  }, [at, months.length]);

  const go = (i: number) => setPicked(months[Math.max(0, Math.min(months.length - 1, i))]);
  const list = monthRows(rows, month);
  return (
    <section className={h.sec} id="calendar"
      onKeyDown={(e) => { if (e.key === "ArrowLeft") go(at - 1); if (e.key === "ArrowRight") go(at + 1); }}>
      <h2>학사일정</h2>
      <div className={s.top}>
        <button type="button" aria-label="이전 달" disabled={at === 0} onClick={() => go(at - 1)}><Icon name="arrow" /></button>
        <h3 aria-live="polite">{month.slice(0, 4)}년 {Number(month.slice(5))}월</h3>
        <button type="button" aria-label="다음 달" disabled={at === months.length - 1} onClick={() => go(at + 1)}><Icon name="arrow" /></button>
      </div>
      <div className={s.months} ref={chips} role="group" aria-label="달 고르기">
        {months.map((m, i) => (
          <button key={m} type="button" aria-pressed={m === month} onClick={() => setPicked(m)}>
            {i === 0 || m.endsWith("-01") ? `${m.slice(2, 4)}년 ` : ""}{Number(m.slice(5))}월
          </button>
        ))}
      </div>
      <ul className={s.list}>
        {list.map((r) => (
          <li key={`${r.from}${r.to}${r.title}${r.saved?.id ?? ""}`} data-past={r.to < today ? "" : undefined} data-mine={r.saved ? "" : undefined}>
            <time dateTime={r.from}>{r.from === r.to ? day(r.from) : `${day(r.from)} – ${day(r.to)}`}</time>
            {r.saved
              ? <a href={r.saved.url} target="_blank" rel="noopener noreferrer" onClick={() => recordView(r.saved!.id)}>{r.title}</a>
              : <strong>{r.title}</strong>}
            <small>{r.saved ? <><Icon name="bookmark" size={20} />저장한 마감</> : "학사일정"}</small>
          </li>
        ))}
        {list.length === 0 ? <li className={s.none}>다른 달을 눌러 일정을 살펴보세요.</li> : null}
      </ul>
    </section>
  );
}
