"use client";

import { useRef, useState } from "react";
import type { Pen, Stroke } from "@/lib/story";
import { Glyph } from "./Glyph";
import { Palette, SizeSlider } from "./StoryTools";
import s from "./storyEditor.module.css";

const PENS = [["pen", "펜", "pen"], ["arrow", "화살표", "arrowUp"], ["marker", "형광펜", "marker"], ["neon", "네온", "neon"], ["eraser", "지우개", "eraser"]] as const;
export type Brush = { pen: Pen; color: string; size: number };
export const BRUSH: Brush = { pen: "pen", color: "#ffffff", size: 22 };

/** 그리기. 그리는 중인 획(live)은 끝날 때 strokes에 들어간다 */
export function StoryDraw({ brush, onBrush, scale, live, onLive, onStroke, canUndo, onUndo, onDone, onDropper }: { brush: Brush; onBrush: (brush: Brush) => void; scale: number; live: Stroke | null; onLive: (live: Stroke | null) => void; onStroke: (stroke: Stroke) => void; canUndo: boolean; onUndo: () => void; onDone: () => void; onDropper: () => void }) {
  const finger = useRef<number | null>(null), [cursor, setCursor] = useState<{ x: number; y: number } | null>(null);
  const spot = (e: React.PointerEvent): [number, number] => { const box = e.currentTarget.getBoundingClientRect(); return [(e.clientX - box.left) / scale, (e.clientY - box.top) / scale]; };
  function end(e: React.PointerEvent) {
    if (finger.current !== e.pointerId) return;
    finger.current = null;
    if (live) onStroke(live);
    onLive(null);
  }
  const wide = brush.size * scale * (brush.pen === "eraser" ? 1.6 : 1);
  return (
    <>
      <div className={s.paper} role="img" aria-label="그리는 자리"
        onPointerDown={(e) => { if (finger.current !== null || e.button) return; e.currentTarget.setPointerCapture(e.pointerId); finger.current = e.pointerId; onLive({ ...brush, points: [spot(e)] }); }}
        onPointerMove={(e) => { if (e.pointerType === "mouse") { const box = e.currentTarget.getBoundingClientRect(); setCursor({ x: e.clientX - box.left, y: e.clientY - box.top }); } if (finger.current === e.pointerId && live) onLive({ ...live, points: [...live.points, spot(e)] }); }}
        onPointerUp={end} onPointerCancel={end} onPointerLeave={() => setCursor(null)}>
        {cursor ? <i style={{ left: cursor.x, top: cursor.y, width: wide, height: wide }} /> : null}
      </div>
      {live ? null : (
        <>
          <div className={s.pens} role="group" aria-label="그리기 도구">{PENS.map(([pen, name, glyph]) => <button key={pen} type="button" aria-label={name} aria-pressed={brush.pen === pen} onClick={() => onBrush({ ...brush, pen })}><i><Glyph name={glyph} size={16} /></i></button>)}</div>
          {canUndo ? <button type="button" className={s.act} data-side="left" onClick={onUndo}>되돌리기</button> : null}
          <button type="button" className={s.act} data-side="right" onClick={onDone}>완료</button>
          <SizeSlider label="굵기" min={8} max={90} value={brush.size} onChange={(size) => onBrush({ ...brush, size })} />
          {brush.pen === "eraser" ? null : <div className={s.under}><Palette value={brush.color} onPick={(color) => onBrush({ ...brush, color })} onDropper={onDropper} /></div>}
        </>
      )}
    </>
  );
}
