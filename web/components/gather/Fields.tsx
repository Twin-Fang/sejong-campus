"use client";

import { useState } from "react";
import { Chip } from "@/components/Chip";
import t from "@/components/market/trade.module.css";
import { TextField } from "@/components/TextField";
import { dayText } from "@/lib/meet";
import { seoulTime } from "@/lib/when";
import s from "./gather.module.css";

const DAY_MS = 86_400_000;
/** 오늘부터 며칠 뒤의 서울 날짜 */
export const dayAfter = (days: number) => seoulTime(Date.now() + days * DAY_MS).slice(0, 10);

/** 날짜는 오늘과 내일을 바로 고르고, 시각은 따로 적는다. value는 "2026-12-26T12:30"이고 덜 골랐으면 한쪽이 비어 있다 */
export function DayTime({ value, onChange, dayLabel, timeLabel, maxDays }: { value: string; onChange: (value: string) => void; dayLabel: string; timeLabel: string; /** 며칠 뒤까지 고를 수 있는지 */ maxDays: number }) {
  const [date, time = ""] = value.split("T"), quick = [dayAfter(0), dayAfter(1)], [other, setOther] = useState(date !== "" && !quick.includes(date));
  const change = (nextDate: string, nextTime: string) => onChange(`${nextDate}T${nextTime}`);
  return (
    <>
      <div className={t.choose}>
        <p>{dayLabel}</p>
        <div role="group" aria-label={dayLabel}>
          {quick.map((it, i) => <Chip key={it} selected={!other && date === it} onClick={() => { setOther(false); change(it, time); }}>{["오늘", "내일"][i]}</Chip>)}
          <Chip selected={other} onClick={() => setOther(true)}>{other && date ? dayText(date) : "다른 날"}</Chip>
        </div>
        {other ? <input className={s.date} type="date" aria-label={`${dayLabel} 고르기`} min={quick[0]} max={dayAfter(maxDays)} value={date} onChange={(e) => change(e.target.value, time)} /> : null}
      </div>
      <TextField label={timeLabel} type="time" value={time} onChange={(e) => change(date, e.target.value)} />
    </>
  );
}

/** 하나씩 늘리고 줄이는 수 */
export function Counter({ label, name, value, min, max, onChange }: { label: string; /** 버튼을 읽어 줄 이름 */ name: string; value: number; min: number; max: number; onChange: (value: number) => void }) {
  return (
    <div className={s.counter} role="group" aria-label={name}>
      <b>{label}</b>
      <button type="button" aria-label={`${name} 한 명 줄이기`} disabled={value <= min} onClick={() => onChange(value - 1)}>−</button>
      <output>{value}명</output>
      <button type="button" aria-label={`${name} 한 명 늘리기`} disabled={value >= max} onClick={() => onChange(value + 1)}>+</button>
    </div>
  );
}

/** 자주 가는 곳에서 고르거나 직접 적는다 */
export function PlacePicker({ label, places, value, onChange, placeholder }: { label: string; places: string[]; value: string; onChange: (value: string) => void; placeholder: string }) {
  const [writing, setWriting] = useState(value !== "" && !places.includes(value));
  return (
    <div className={t.choose}>
      <p>{label}</p>
      <div role="group" aria-label={label}>
        {places.map((it) => <Chip key={it} selected={!writing && it === value} onClick={() => { setWriting(false); onChange(it); }}>{it}</Chip>)}
        <Chip selected={writing} onClick={() => { setWriting(true); onChange(""); }}>직접 적기</Chip>
      </div>
      {writing ? <TextField className={s.typed} label={`${label} 직접 적기`} placeholder={placeholder} maxLength={30} autoFocus value={value} onChange={(e) => onChange(e.target.value)} /> : null}
    </div>
  );
}
