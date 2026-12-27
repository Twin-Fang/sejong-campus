"use client";

import { useLayoutEffect, useRef, useState, type ReactNode, type RefObject } from "react";
import { COLORS } from "@/lib/story";
import { Glyph } from "./Glyph";
import s from "./storyEditor.module.css";

/** 왼쪽 끝에 반쯤 숨은 크기 막대. 위로 갈수록 크다 */
export function SizeSlider({ label, min, max, step = 1, value, raised, onChange }: { label: string; min: number; max: number; step?: number; value: number; /** 자판이 있어 위로 올리고 줄인다 */ raised?: boolean; onChange: (value: number) => void }) {
  return <label className={s.slider} data-keys={raised || undefined}><input type="range" aria-label={label} min={min} max={max} step={step} value={value} onChange={(e) => onChange(Number(e.target.value))} /></label>;
}

/** 스포이트와 색 아홉 개씩 세 쪽 */
export function Palette({ value, onPick, onDropper }: { value: string | null; onPick: (color: string) => void; onDropper: () => void }) {
  const [page, setPage] = useState(0);
  return (
    <div className={s.palette} role="group" aria-label="색">
      <button type="button" className={s.dropper} aria-label="사진에서 색 고르기" onClick={onDropper}><Glyph name="dropper" size={20} /></button>
      <div className={s.pages} onScroll={(e) => setPage(Math.round(e.currentTarget.scrollLeft / e.currentTarget.clientWidth))}>
        {COLORS.map((colors, i) => <div key={i}>{colors.map(([color, name]) => <button key={color} type="button" aria-label={name} aria-pressed={color === value} style={{ background: color }} onClick={() => onPick(color)} />)}</div>)}
      </div>
      <span className={s.pageDots} aria-hidden="true">{COLORS.map((_, i) => <i key={i} data-on={i === page ? "" : undefined} />)}</span>
    </div>
  );
}

const SETTLE_MS = 110;
/** 옆으로 미는 목록. 누르거나 밀어서 가운데에 온 것이 골라진다 */
export function Carousel<T extends string>({ label, className, options, value, onChange }: { label: string; className: string; options: { id: T; name: string; node: ReactNode }[]; value: T; onChange: (id: T) => void }) {
  const ref = useRef<HTMLDivElement>(null), timer = useRef(0), started = useRef(false);
  useLayoutEffect(() => {
    const el = ref.current!, on = el.querySelector<HTMLElement>("[aria-pressed=true]")!;
    el.scrollTo({ left: on.offsetLeft + on.offsetWidth / 2 - el.clientWidth / 2, behavior: started.current && !matchMedia("(prefers-reduced-motion: reduce)").matches ? "smooth" : "instant" });
    started.current = true;
    return () => clearTimeout(timer.current);
  }, [value]);
  function settle() {
    const el = ref.current;
    if (!el) return;
    const middle = el.scrollLeft + el.clientWidth / 2, gaps = ([...el.children] as HTMLElement[]).map((it) => Math.abs(it.offsetLeft + it.offsetWidth / 2 - middle));
    const id = options[gaps.indexOf(Math.min(...gaps))].id;
    if (id !== value) onChange(id);
  }
  return (
    <div ref={ref} className={`${s.carousel} ${className}`} role="group" aria-label={label} onScroll={() => { clearTimeout(timer.current); timer.current = window.setTimeout(settle, SETTLE_MS); }}>
      {options.map((it) => <button key={it.id} type="button" aria-label={it.name} aria-pressed={it.id === value} onClick={() => onChange(it.id)}>{it.node}</button>)}
    </div>
  );
}

/** 사진을 눌러 그 자리의 색을 고른다. 누른 채 옮기면 색이 따라 바뀐다 */
export function ColorPicker({ canvas, onPick }: { canvas: RefObject<HTMLCanvasElement | null>; onPick: (color: string) => void }) {
  const [spot, setSpot] = useState<{ x: number; y: number; color: string } | null>(null);
  function look(e: React.PointerEvent) {
    const el = canvas.current!, box = el.getBoundingClientRect(), x = Math.min(box.width - 1, Math.max(0, e.clientX - box.left)), y = Math.min(box.height - 1, Math.max(0, e.clientY - box.top));
    const [r, g, b] = el.getContext("2d")!.getImageData((x / box.width) * el.width, (y / box.height) * el.height, 1, 1).data;
    const color = `#${[r, g, b].map((it) => it.toString(16).padStart(2, "0")).join("")}`;
    setSpot({ x, y, color });
    return color;
  }
  return (
    <div className={s.picker} onMouseDown={(e) => e.preventDefault()} onPointerDown={(e) => { e.preventDefault(); e.currentTarget.setPointerCapture(e.pointerId); look(e); }} onPointerMove={(e) => { if (spot) look(e); }} onPointerUp={(e) => onPick(look(e))} onPointerCancel={() => setSpot(null)}>
      {spot ? <i className={s.loupe} style={{ left: spot.x, top: spot.y, background: spot.color }} /> : <p className={s.guide} role="status">사진에서 고를 색을 눌러 주세요</p>}
    </div>
  );
}
