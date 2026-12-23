"use client";

import { useEffect, useRef } from "react";
import s from "./ui.module.css";

// 벡터 글자: 아이콘과 같은 굵고 둥근 선으로 그린 글자. [너비, 선]
const GLYPH: Record<string, [number, string]> = {
  C: [40, "M35 13A19 24 0 1 0 35 43"], A: [40, "M4 52 20 4 36 52M10.5 36H29.5"], M: [44, "M4 52V4L22 34 40 4V52"],
  P: [36, "M6 52V4H20A14 14 0 0 1 20 32H6"], U: [40, "M4 4V34A16 18 0 0 0 36 34V4"],
  S: [40, "M32 14C32 8 27 4 20 4 12 4 7 9 7 16 7 24 13 27 20 28 27 29 33 32 33 40 33 47 28 52 20 52 12 52 7 48 6 42"],
  G: [40, "M35 13A19 24 0 1 0 36 38V30H24"], E: [34, "M31 4H6V52H31M6 28H27"], J: [34, "M10 4H30V38A13 14 0 0 1 4 38"],
  O: [40, "M20 4A16 24 0 1 0 20 52A16 24 0 1 0 20 4Z"], N: [40, "M5 52V4L35 52V4"],
};
const TEXT = "SEJONG CAMPUS";
const BOTTOM = 56.5;
const GRAVITY = 2400;
const HOPS = 6; // 점이 밟고 지나가는 글자 수(SEJONG)

type Letter = { x: number; w: number; d: string; s: number; v: number };
function layout() {
  const letters: Letter[] = [];
  let x = 0;
  let floorX = 0;
  for (const ch of TEXT) {
    if (ch === " ") { floorX = x + 8; x += 28; continue; }
    const [w, d] = GLYPH[ch];
    letters.push({ x, w, d, s: 0, v: 0 });
    x += w + 11;
  }
  return { letters, width: x, floorX };
}
const LAYOUT = layout();
const f = (n: number) => n.toFixed(1);
const letterTransform = (l: Letter) =>
  `translate(${f(l.x + l.w / 2)} ${BOTTOM}) scale(${(1 + l.s * 0.45).toFixed(3)} ${(1 - l.s).toFixed(3)}) translate(${f(-l.w / 2)} ${-BOTTOM})`;

/** 글자 위를 크림슨 점이 튀며 지나간다. 밟힌 글자는 눌렸다가 돌아온다. */
export function Wordmark({ height = 17 }: { height?: number }) {
  const ref = useRef<SVGSVGElement>(null);
  useEffect(() => {
    const svg = ref.current;
    if (!svg || matchMedia("(prefers-reduced-motion: reduce)").matches) return;
    const groups = svg.querySelectorAll<SVGGElement>(":scope > g");
    const ballEl = groups[groups.length - 1];
    const letters = LAYOUT.letters.map((l) => ({ ...l }));
    const floorX = LAYOUT.floorX;
    const b = { x: floorX, y: BOTTOM, vx: 0, vy: 0, q: 0, qv: 0 };
    let mode: "rest" | "air" | "hold" = "rest";
    let t = 1;
    let to = HOPS;
    const top = (l: Letter) => BOTTOM - 57 * (1 - l.s);
    const tx = (i: number) => (i < HOPS ? letters[i].x + letters[i].w / 2 : floorX);
    const ty = (i: number) => (i < HOPS ? top(letters[i]) : BOTTOM);
    // 꼭대기 높이 h로 뛰어 i번째 자리에 떨어지도록 처음 속도를 정한다
    function launch(i: number, h: number) {
      to = i;
      const vy = -Math.sqrt(2 * GRAVITY * h);
      const T = (-vy + Math.sqrt(vy * vy + 2 * GRAVITY * Math.max(ty(i) - b.y, -h * 0.9))) / GRAVITY;
      b.vy = vy; b.vx = (tx(i) - b.x) / T; mode = "air";
    }
    function step(dt: number) {
      for (const l of letters) { l.v += (-600 * l.s - 14 * l.v) * dt; l.s += l.v * dt; }
      b.qv += (-900 * b.q - 22 * b.qv) * dt; b.q += b.qv * dt;
      if (mode === "air") {
        b.vy += GRAVITY * dt; b.x += b.vx * dt; b.y += b.vy * dt;
        if (b.vy > 0 && b.y >= ty(to)) {
          b.x = tx(to); b.y = ty(to); b.qv += b.vy / 60;
          if (to < HOPS) { letters[to].v += b.vy / 36; mode = "hold"; t = 0.13; } // 글자를 밟는다
          else if (b.vy > 110) { b.vy *= -0.45; b.vx = 0; } // 바닥에서 튄다
          else { b.vy = 0; mode = "rest"; t = 2.2; }
        }
      } else if (mode === "hold") { b.y = top(letters[to]); if ((t -= dt) <= 0) launch(to + 1, 28); }
      else if ((t -= dt) <= 0) launch(0, 150);
    }
    function draw() {
      letters.forEach((l, i) => groups[i].setAttribute("transform", letterTransform(l)));
      ballEl.setAttribute("transform", `translate(${f(b.x)} ${f(b.y)}) scale(${(1 + b.q * 0.5).toFixed(3)} ${(1 - b.q).toFixed(3)})`);
    }
    let raf = 0;
    let last = performance.now();
    function frame(now: number) {
      const dt = Math.min(0.033, (now - last) / 1000);
      last = now;
      for (let i = 0; i < 4; i++) step(dt / 4);
      draw();
      raf = requestAnimationFrame(frame);
    }
    raf = requestAnimationFrame(frame);
    return () => cancelAnimationFrame(raf);
  }, []);
  return (
    <span className={s.wordmark} role="img" aria-label={TEXT}>
      <svg ref={ref} viewBox={`-5 -5 ${LAYOUT.width} 66`} height={height} aria-hidden="true">
        {LAYOUT.letters.map((l, i) => (
          <g key={i} transform={letterTransform(l)}><path d={l.d} /></g>
        ))}
        <g transform={`translate(${f(LAYOUT.floorX)} ${BOTTOM})`}><circle cy={-8} r={8} /></g>
      </svg>
    </span>
  );
}
