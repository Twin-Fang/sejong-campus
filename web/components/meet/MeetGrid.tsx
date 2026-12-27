"use client";

import { useRef, useState, type CSSProperties, type KeyboardEvent, type MouseEvent, type PointerEvent } from "react";
import type { Meet } from "@/lib/api";
import { dayText, rowsOf, slotOf, toTime, weekday } from "@/lib/meet";
import s from "./meet.module.css";

/** 표의 칸. day는 몇 번째 날짜, row는 몇 번째 시각인지다 */
export type Cell = { day: number; row: number };
/** from에서 to까지 끌었다. extend면 키보드로 from의 상태를 이어 간다 */
export type Drag = { from: Cell; to: Cell; extend: boolean };
type View = { /** 시각 뒤에 읽어 줄 말 */ label: string; selected: boolean; style?: CSSProperties; [data: `data-${string}`]: string | undefined };

const ARROWS: Record<string, [number, number]> = { ArrowLeft: [-1, 0], ArrowRight: [1, 0], ArrowUp: [0, -1], ArrowDown: [0, 1] };
const same = (a: Cell, b: Cell) => a.day === b.day && a.row === b.row;
function cellOf(target: Element | null): Cell | null {
  const at = target?.closest<HTMLElement>("[data-cell]")?.dataset.cell?.split("-").map(Number);
  return at ? { day: at[0], row: at[1] } : null;
}

/**
 * 날짜와 30분 칸의 표. 마우스로 끌고, 화살표로 옮겨 스페이스로 누르고, Shift와 화살표로 이어 고른다.
 * paint면 손가락으로도 끈다. 아니면 손가락은 화면을 움직이고 누른 칸만 고른다. 끄는 동안 onDrag, 놓으면 onEnd를 부른다
 */
export function MeetGrid({ table, label, paint = false, view, onDrag, onEnd }: { table: Pick<Meet, "dates" | "startTime" | "endTime">; label: string; paint?: boolean; view: (slot: string) => View; onDrag: (drag: Drag) => void; onEnd: (drag: Drag) => void }) {
  const { dates } = table, rows = rowsOf(table), box = useRef<HTMLDivElement>(null);
  const pointer = useRef<Drag | null>(null), keys = useRef<Drag | null>(null), handled = useRef(false);
  const [chosen, setChosen] = useState<Cell>({ day: 0, row: 0 });
  // 만든 사람이 날짜나 시간을 줄이면 있던 칸이 사라진다
  const focused = { day: Math.min(chosen.day, dates.length - 1), row: Math.min(chosen.row, rows.length - 1) };

  function down(e: PointerEvent) {
    handled.current = false;
    if (!e.isPrimary || e.button !== 0 || (!paint && e.pointerType !== "mouse")) return;
    const cell = cellOf(e.target as Element);
    if (!cell) return;
    handled.current = true;
    e.currentTarget.setPointerCapture(e.pointerId);
    pointer.current = { from: cell, to: cell, extend: false };
    setChosen(cell);
    onDrag(pointer.current);
  }
  function move(e: PointerEvent) {
    if (!pointer.current || !e.isPrimary) return;
    const under = document.elementFromPoint(e.clientX, e.clientY), cell = box.current!.contains(under) ? cellOf(under) : null;
    if (!cell || same(cell, pointer.current.to)) return;
    pointer.current = { ...pointer.current, to: cell };
    onDrag(pointer.current);
  }
  function up(e: PointerEvent) {
    if (!pointer.current || !e.isPrimary) return;
    onEnd(pointer.current);
    pointer.current = null;
  }
  // 손가락으로 누르거나 화면 낭독기가 눌렀을 때
  function click(e: MouseEvent) {
    const cell = handled.current ? null : cellOf(e.target as Element);
    handled.current = false;
    if (!cell) return;
    setChosen(cell);
    onEnd({ from: cell, to: cell, extend: false });
  }
  function key(e: KeyboardEvent) {
    const step = ARROWS[e.key];
    if (e.key === " " || e.key === "Enter") {
      e.preventDefault();
      onEnd({ from: focused, to: focused, extend: false });
    } else if (step) {
      e.preventDefault();
      const next = { day: Math.min(Math.max(focused.day + step[0], 0), dates.length - 1), row: Math.min(Math.max(focused.row + step[1], 0), rows.length - 1) };
      if (e.shiftKey) {
        keys.current = { from: keys.current?.from ?? focused, to: next, extend: true };
        onDrag(keys.current);
      }
      setChosen(next);
      box.current!.querySelector<HTMLElement>(`[data-cell="${next.day}-${next.row}"]`)?.focus();
    }
  }
  function endKeys() {
    if (keys.current) onEnd(keys.current);
    keys.current = null;
  }
  return (
    <div className={s.scroll}>
      <div ref={box} role="grid" aria-label={label} aria-multiselectable="true" className={s.grid} data-paint={paint || undefined} style={{ "--days": dates.length } as CSSProperties}
        onPointerDown={down} onPointerMove={move} onPointerUp={up} onPointerCancel={up} onClick={click} onFocus={(e) => { const cell = cellOf(e.target); if (cell) setChosen(cell); }} onKeyDown={key} onKeyUp={(e) => { if (e.key === "Shift") endKeys(); }} onBlur={(e) => { if (!e.currentTarget.contains(e.relatedTarget)) endKeys(); }}>
        <div role="row">
          <span role="columnheader" className={s.corner} aria-label="시각" />
          {dates.map((date, i) => <span key={date} role="columnheader" className={s.day} aria-label={dayText(date)}>{weekday(date)}<b>{!i || date.endsWith("-01") || date.slice(0, 7) !== dates[i - 1].slice(0, 7) ? `${Number(date.slice(5, 7))}/` : ""}{Number(date.slice(8))}</b></span>)}
        </div>
        {rows.map((minute, row) => (
          <div key={minute} role="row">
            <span role="rowheader" className={s.time} aria-label={toTime(minute)}>{!row || minute % 60 === 0 ? <span>{toTime(minute)}</span> : null}</span>
            {dates.map((date, day) => {
              const { label: said, selected, ...rest } = view(slotOf(date, minute));
              return <span key={date} role="gridcell" className={s.cell} data-cell={`${day}-${row}`} data-hour={minute % 60 === 0 || undefined} aria-selected={selected} aria-label={`${dayText(date)} ${toTime(minute)}, ${said}`} tabIndex={same(focused, { day, row }) ? 0 : -1} {...rest} />;
            })}
          </div>
        ))}
      </div>
    </div>
  );
}
