import type { ReactNode } from "react";
import { byDay } from "@/lib/interview";
import { dayText } from "@/lib/meet";
import { clock } from "@/lib/when";
import s from "./recruit.module.css";

/** 날마다 나눈 면접 시간. note는 시간 아래의 작은 글이다. onPick이 없으면 보기만 한다 */
export const Slots = ({ slots, noteOf, isPicked, isFull, isEmpty, onPick }: { slots: string[]; noteOf?: (slot: string) => ReactNode; isPicked?: (slot: string) => boolean; isFull?: (slot: string) => boolean; isEmpty?: (slot: string) => boolean; onPick?: (slot: string) => void }) => byDay(slots).map(([day, times]) => (
  <div key={day} role="group" aria-label={dayText(day)}>
    <p className={s.day}>{dayText(day)}</p>
    <div className={s.slots}>
      {times.map((it) => { const inside = <>{clock(it)}{noteOf ? <small>{noteOf(it)}</small> : null}</>; return onPick ? <button key={it} type="button" aria-pressed={isPicked?.(it)} disabled={isFull?.(it)} onClick={() => onPick(it)}>{inside}</button> : <span key={it} data-empty={isEmpty?.(it) || undefined}>{inside}</span>; })}
    </div>
  </div>
));
