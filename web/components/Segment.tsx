"use client";

import { useState, type CSSProperties } from "react";
import s from "./Segment.module.css";

type Props<T> = { label: string; options: readonly { value: T; label: string }[]; value: T; onChange: (value: T) => void };

/** 여럿 가운데 하나를 고르는 스위치. 고른 칸이 물처럼 흘러 옮겨 간다. 앱의 AppSegment와 같다. */
export function Segment<T extends string>({ label, options, value, onChange }: Props<T>) {
  const index = options.findIndex((o) => o.value === value);
  // 어느 쪽으로 가는지에 따라 먼저 늘어나는 끝이 다르다
  const [move, setMove] = useState<{ index: number; dir?: "next" | "prev" }>({ index });
  if (move.index !== index) setMove({ index, dir: index > move.index ? "next" : "prev" });
  return (
    <div className={s.root} role="group" aria-label={label}>
      <div className={s.track} aria-hidden="true">
        <div className={s.drop} data-dir={move.dir} style={{ "--i": index, "--n": options.length } as CSSProperties}><span key={index} /></div>
      </div>
      {options.map((o) => <button key={o.value} type="button" aria-pressed={o.value === value} onClick={() => onChange(o.value)}>{o.label}</button>)}
    </div>
  );
}
