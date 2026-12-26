"use client";

import { useEffect, useLayoutEffect, useRef } from "react";
import type { GameResult, GameType, LadderResult, ReelFood, WheelItem } from "@/lib/api";
import { ladderPath, PASS, SPINNING_MS } from "@/lib/game";
import { FoodArt } from "./FoodArt";
import { beep } from "./sound";
import s from "./game.module.css";

/** 돌기 전에 보일 것. 고른 것이 바뀌면 함께 바뀐다 */
export type Idle = { foods: ReelFood[]; names: string[]; items: WheelItem[] };
type Moving = { /** 이미 지난 시간. 늦게 들어온 화면도 모두와 같은 자리에서 움직인다 */ elapsed: () => number };

const COLORS = ["#a60028", "#135fcd", "#00745f", "#b7791f", "#6d50cb", "#3c4654"], SLICES = ["#f7ccd5", "#cfe0fa", "#bfeedd", "#fbe08a", "#ddd3fb", "#d9dde3"];
const isStill = () => matchMedia("(prefers-reduced-motion: reduce)").matches;

/** 게임 판. moving이 있으면 정해진 결과까지 움직이고 다 움직이면 onDone을 부른다. 화면은 받은 결과를 보일 뿐 정하지 않는다 */
export function Stage({ game, result, idle, moving, onDone }: { game: GameType; result: GameResult | null; idle: Idle; moving: Moving | null; onDone: () => void }) {
  const box = useRef<HTMLDivElement>(null), done = useRef(onDone);
  useEffect(() => { done.current = onDone; });
  useEffect(() => {
    if (!moving) return;
    // 아래를 보던 화면에서도 도는 것이 보이게 한다
    const { top, bottom } = box.current!.getBoundingClientRect(), still = isStill();
    if (top < 0 || bottom > innerHeight) box.current!.scrollIntoView({ behavior: still ? "auto" : "smooth", block: "center" });
    if (still) return done.current();
    const timer = setTimeout(() => { done.current(); if (box.current) celebrate(box.current); }, Math.max(SPINNING_MS[game] - moving.elapsed(), 0));
    return () => clearTimeout(timer);
  }, [moving, game]);
  return (
    <div ref={box} className={s.stage} data-game={game} aria-hidden="true">
      {game === "LUNCH" ? <Reel lunch={result?.lunch ?? null} foods={idle.foods} moving={moving} />
        : game === "LADDER" ? <Ladder ladder={result?.ladder ?? null} names={idle.names} moving={moving} />
        : <Wheel wheel={result?.wheel ?? null} items={idle.items} moving={moving} />}
    </div>
  );
}

const CELL = 100;
function Reel({ lunch, foods, moving }: { lunch: { reel: ReelFood[]; index: number } | null; foods: ReelFood[]; moving: Moving | null }) {
  const strip = useRef<HTMLDivElement>(null);
  // 돌기 전에는 아무 음식 셋을 보인다
  const cells = lunch?.reel ?? (foods.length ? [0, 1, 2].map((i) => foods[i % foods.length]) : []), to = -((lunch?.index ?? 1) - 1) * CELL;
  useLayoutEffect(() => {
    if (!moving || isStill()) return;
    const el = strip.current!;
    const spin = el.animate([{ transform: "translateY(0)" }, { transform: `translateY(${to - 14}px)`, offset: 0.93 }, { transform: `translateY(${to}px)` }], { duration: SPINNING_MS.LUNCH, easing: "cubic-bezier(.13,.68,.16,1)" });
    spin.currentTime = moving.elapsed();
    let frame = 0, last = 0;
    const tick = () => {
      const at = Math.floor(-new DOMMatrix(getComputedStyle(el).transform).m42 / CELL);
      if (at !== last) beep(620, 0.02);
      last = at;
      frame = requestAnimationFrame(tick);
    };
    tick();
    return () => { spin.cancel(); cancelAnimationFrame(frame); };
  }, [moving, to]);
  return (
    <div className={s.reel}>
      <div ref={strip} style={{ transform: `translateY(${to}px)` }}>
        {cells.map((it, i) => <div key={i} className={s.cell}><FoodArt food={it} /><span>{it.name}<small>{it.detail}</small></span></div>)}
      </div>
      {cells.length ? null : <p className={s.nothing}>고를 음식이 없어요</p>}
    </div>
  );
}

const DISC = 6, RADIUS = 49;
function Wheel({ wheel, items: idle, moving }: { wheel: { items: WheelItem[]; index: number; at: number } | null; items: WheelItem[]; moving: Moving | null }) {
  const disc = useRef<HTMLDivElement>(null), pointer = useRef<SVGSVGElement>(null);
  const items = wheel?.items ?? idle, total = items.reduce((sum, it) => sum + it.weight, 0);
  const starts = items.map((_, i) => (items.slice(0, i).reduce((sum, it) => sum + it.weight, 0) / total) * 360);
  const end = wheel ? 360 - (starts[wheel.index] + ((items[wheel.index].weight / total) * 360) * wheel.at) : 0;
  useLayoutEffect(() => {
    if (!moving || !wheel || isStill()) return;
    let frame = 0, last = -1, kick = 0;
    const cuts = starts, turn = end + 360 * DISC;
    const tick = () => {
      const progress = Math.min(1, moving.elapsed() / SPINNING_MS.WHEEL), angle = turn * (1 - (1 - progress) ** 3.6);
      disc.current!.style.transform = `rotate(${angle}deg)`;
      const under = cuts.findLastIndex((it) => it <= (360 - (angle % 360)) % 360);
      if (under !== last && last >= 0) { kick = Math.min(26, 14 + (1 - progress) * 14); beep(1100, 0.02); }
      last = under;
      kick *= 0.86;
      pointer.current!.style.transform = `rotate(${-kick}deg)`;
      if (progress < 1) frame = requestAnimationFrame(tick);
    };
    tick();
    const needle = pointer.current!;
    return () => { cancelAnimationFrame(frame); needle.style.transform = ""; };
    // 칸의 자리는 결과가 같으면 같다
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [moving]);
  return (
    <div className={s.wheel}>
      <svg ref={pointer} width="28" height="42" viewBox="-1 -6 28 42"><path d="M13 33 2.5 12a11.5 11.5 0 1 1 21 0Z" fill="#c3002f" stroke="#fff" strokeWidth="2" /></svg>
      <div ref={disc} style={{ transform: `rotate(${end}deg)` }}>
        <svg viewBox="0 0 100 100">
          {items.length > 1 ? null : <circle cx="50" cy="50" r={RADIUS} fill={SLICES[0]} />}
          {items.map((it, i) => {
            const size = (it.weight / total) * 360, middle = starts[i] + size / 2, color = SLICES[i === items.length - 1 && items.length % 6 === 1 ? 3 : i % 6];
            const thin = size < 24, font = thin ? (size < 14 ? 3.4 : 4.2) : size < 40 ? 5 : 6.2, room = size < 180 ? 70 * Math.tan((size * Math.PI) / 360) : 70, name = it.name.length > 6 ? `${it.name.slice(0, 5)}…` : it.name;
            return (
              <g key={i}>
                {items.length > 1 ? <path d={`M50 50 L${edge(starts[i])} A${RADIUS} ${RADIUS} 0 ${size > 180 ? 1 : 0} 1 ${edge(starts[i] + size)}Z`} fill={color} stroke="#fff" strokeWidth=".8" /> : null}
                <text ref={thin ? undefined : (el) => shrink(el, font, room)} transform={`rotate(${middle} 50 50)${thin ? " rotate(90 50 12) translate(5 1.5)" : ""}`} x="50" y={thin ? 12 : 15} textAnchor="middle" fontSize={font} fontWeight="800" fill="#1a1c20">{name}</text>
              </g>
            );
          })}
        </svg>
      </div>
      <i />
    </div>
  );
}
/** 긴 이름이 옆 칸으로 넘어가지 않게 칸의 폭에 맞춰 글자를 줄인다. 앱과 같다 */
function shrink(el: SVGTextElement | null, font: number, room: number) {
  if (!el) return;
  el.setAttribute("font-size", `${font}`);
  const width = el.getComputedTextLength();
  if (width > room) el.setAttribute("font-size", `${(font * room) / width}`);
}
const edge = (degree: number) => [50 + RADIUS * Math.sin((degree * Math.PI) / 180), 50 - RADIUS * Math.cos((degree * Math.PI) / 180)].map((it) => it.toFixed(2)).join();

const HEIGHT = 250, ROWS = 10, TRAVEL_MS = 3400;
// 모든 화면에서 같은 빠르기로 내려가게, 가로 길이는 정해 둔 폭으로 잰다
const NOMINAL_WIDTH = 360;
function Ladder({ ladder, names: idle, moving }: { ladder: LadderResult | null; names: string[]; moving: Moving | null }) {
  const box = useRef<HTMLDivElement>(null), names = ladder?.names ?? idle, count = Math.max(names.length, 1);
  const x = (column: number) => ((column + 0.5) / count) * 100, y = (row: number) => (row / ROWS) * HEIGHT;
  useLayoutEffect(() => {
    if (!moving || !ladder || isStill()) return;
    const root = box.current!, elapsed = moving.elapsed(), started: Animation[] = [];
    const start = (el: Element, frames: Keyframe[], options: KeyframeAnimationOptions) => { const it = el.animate(frames, { fill: "backwards", ...options }); it.currentTime = elapsed; started.push(it); };
    ladder.names.forEach((_, i) => {
      const path = ladderPath(ladder.rungs, i), lengths = path.slice(1).map((to, k) => Math.abs(to.row - path[k].row) * (HEIGHT / ROWS) + Math.abs(to.column - path[k].column) * (NOMINAL_WIDTH / count));
      const total = lengths.reduce((sum, it) => sum + it, 0), lines = root.querySelectorAll(`[data-line="${i}"]`), at = (it: { column: number; row: number }) => `translate(${x(it.column)}cqw, ${y(it.row)}px)`;
      const frames: Keyframe[] = [{ transform: at(path[0]), offset: 0 }];
      let passed = 0;
      lengths.forEach((length, k) => {
        const axis = path[k].column === path[k + 1].column ? "Y" : "X";
        start(lines[k], [{ transform: `scale${axis}(0)` }, { transform: `scale${axis}(1)` }], { delay: (passed / total) * TRAVEL_MS, duration: Math.max(1, (length / total) * TRAVEL_MS) });
        passed += length;
        frames.push({ transform: at(path[k + 1]), offset: Math.min(1, passed / total) });
      });
      start(root.querySelector(`[data-token="${i}"]`)!, frames, { duration: TRAVEL_MS });
    });
    root.querySelectorAll("[data-outcome]").forEach((it) => start(it, [{ opacity: 0, transform: "scale(.6)" }, { opacity: 1, transform: "scale(1)" }], { delay: TRAVEL_MS, duration: 260, easing: "cubic-bezier(.2,1.6,.4,1)" }));
    root.querySelectorAll("[data-cover]").forEach((it) => start(it, [{ opacity: 1 }, { opacity: 0 }], { delay: TRAVEL_MS, duration: 160, fill: "both" }));
    const arrive = setTimeout(() => beep(740, 0.08), Math.max(TRAVEL_MS - elapsed, 0));
    return () => { clearTimeout(arrive); started.forEach((it) => it.cancel()); };
    // 칸의 자리는 결과가 같으면 같다
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [moving]);
  return (
    <div ref={box} className={s.ladder}>
      <div className={s.ends}>{names.map((it, i) => <span key={i} style={{ color: COLORS[i % 6] }}>{it}</span>)}</div>
      <div className={s.rungs} style={{ height: HEIGHT }}>
        {names.map((_, i) => <i key={i} style={{ left: `calc(${x(i)}% - 2px)`, top: 0, width: 4, height: HEIGHT }} />)}
        {ladder?.rungs.map(([row, column]) => <i key={`${row}-${column}`} style={{ left: `${x(column)}%`, top: y(row + 1) - 2, width: `${100 / count}%`, height: 4 }} />)}
        {ladder ? names.map((_, i) => {
          const path = ladderPath(ladder.rungs, i), last = path.at(-1)!;
          return [
            ...path.slice(1).map((to, k) => {
              const from = path[k], down = from.column === to.column, joint = k > 0 ? 3 : 0;
              return <b key={`${i}-${k}`} data-line={i} style={down
                ? { background: COLORS[i % 6], transformOrigin: "top", left: `calc(${x(from.column)}% - 3px)`, top: y(from.row) - joint, width: 6, height: y(to.row) - y(from.row) + joint }
                : { background: COLORS[i % 6], transformOrigin: to.column > from.column ? "left" : "right", left: `calc(${x(Math.min(from.column, to.column))}% - 3px)`, top: y(from.row) - 3, width: `calc(${100 / count}% + 6px)`, height: 6 }} />;
            }),
            <em key={`${i}-token`} data-token={i} style={{ background: COLORS[i % 6], transform: `translate(${x(last.column)}cqw, ${HEIGHT}px)` }} />,
          ];
        }) : <p><span>타면 가로줄이 생겨요</span></p>}
      </div>
      <div className={`${s.ends} ${s.outcomes}`}>
        {(ladder?.outcomes ?? names).map((it, i) => ladder
          ? <span key={i} data-hit={!moving && it !== PASS ? "" : undefined}><span data-outcome="">{it}</span>{moving ? <u data-cover="">?</u> : null}</span>
          : <span key={i}>?</span>)}
      </div>
    </div>
  );
}

/** 결과가 나온 순간에 흩날리는 종잇조각 */
function celebrate(stage: HTMLElement) {
  for (let i = 0; i < 22; i++) {
    const piece = document.createElement("i"), angle = Math.random() * 2 * Math.PI, far = 70 + Math.random() * 90, x = Math.cos(angle) * far, y = Math.sin(angle) * far;
    piece.className = s.piece;
    piece.style.background = [...COLORS.slice(0, 5), "#f5a300"][i % 6];
    stage.append(piece);
    piece.animate([
      { transform: "translate(0, 0) scale(.4)", opacity: 1 },
      { transform: `translate(${x}px, ${y - 40}px) rotate(${200 + Math.random() * 300}deg)`, opacity: 1, offset: 0.45, easing: "ease-in" },
      { transform: `translate(${x * 1.2}px, ${y + 110}px) rotate(600deg)`, opacity: 0 },
    ], { duration: 1100 + Math.random() * 500, easing: "cubic-bezier(.1,.7,.3,1)" }).onfinish = () => piece.remove();
  }
}
