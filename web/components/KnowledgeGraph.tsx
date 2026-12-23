"use client";

import { useEffect, useRef } from "react";
import s from "./KnowledgeGraph.module.css";

const NS = "http://www.w3.org/2000/svg";
const SAMPLE = ["국가장학금 2차 신청", "동계 해커톤", "AI 집중 교육", "교환학생 모집", "현장실습 인턴", "졸업요건 안내", "창업 동아리", "토익 특강", "기숙사 신청", "수강 정정", "학술제", "멘토링"];

type GNode = { x: number; y: number; r: number; vx: number; vy: number; fx: number; fy: number; el: SVGCircleElement; parent: GNode | null; kids: number; nb: GNode[]; age: number; born: number; word: string };
type GLink = { a: GNode; b: GNode; el: SVGPathElement; t: number };

const rnd = (a: number, b: number) => a + Math.random() * (b - a);
const f = (n: number) => n.toFixed(1);
const clamp = (v: number, a: number, b: number) => Math.max(a, Math.min(b, v));

/** 그래프 하나를 그리고, 멈추는 함수를 돌려준다. 시안의 힘 계산을 그대로 옮겼다. */
function grow(box: HTMLElement, svg: SVGSVGElement, words: string[], capBase: number, onPick?: (word: string) => void) {
  const still = matchMedia("(prefers-reduced-motion: reduce)").matches;
  const w = box.clientWidth, h = box.clientHeight, small = w < 380;
  let alive = true;
  const timers = new Set<ReturnType<typeof setTimeout>>();
  const later = (fn: () => void, ms: number) => { const id = setTimeout(() => { timers.delete(id); if (alive) fn(); }, ms); timers.add(id); };
  svg.setAttribute("viewBox", `0 0 ${w} ${h}`); svg.style.height = `${h}px`; svg.replaceChildren();
  function el<K extends keyof SVGElementTagNameMap>(name: K, attrs: Record<string, string | number>, parent: Element) {
    const n = document.createElementNS(NS, name);
    for (const k in attrs) n.setAttribute(k, String(attrs[k]));
    parent.appendChild(n);
    return n;
  }
  const gL = el("g", {}, svg), gN = el("g", {}, svg), gT = el("g", {}, svg), tip = el("text", { class: s.text }, svg);
  const cx = w / 2, cy = h / 2, rx = Math.min(w * 0.46, 290), ry = h / 2 - 16, cap = Math.round(capBase * (small ? 0.5 : 1));
  const nodes: GNode[] = [], labels: (SVGTextElement & { _n?: GNode })[] = [];
  let links: GLink[] = [], born = 0, hot: GNode | null = null, heat = 0, pre = true;
  const seg = (a: GNode, b: GNode) => `M${f(a.x)} ${f(a.y)}L${f(b.x)} ${f(b.y)}`;
  function link(a: GNode, b: GNode) {
    const p = el("path", { class: s.link, pathLength: 1, d: seg(a, b) }, gL);
    links.push({ a, b, el: p, t: 0 }); a.nb.push(b); b.nb.push(a);
    if (pre) { p.style.transition = "none"; p.classList.add(s.on); return; }
    void svg.getBoundingClientRect(); p.classList.add(s.on);
  }
  function add(x: number, y: number, parent: GNode | null) {
    const mine = !parent || Math.random() < 0.22;
    const c = el("circle", { class: [s.node, s.in, mine ? s.mine : "", parent ? s.fresh : ""].join(" "), cx: f(x), cy: f(y), r: parent ? 2.4 : 9 }, gN);
    const n: GNode = { x, y, r: parent ? 2.4 : 9, vx: 0, vy: 0, fx: 0, fy: 0, el: c, parent, kids: 0, nb: [], age: 0, born: born++, word: parent ? words[born % words.length] : "나" };
    nodes.push(n);
    if (parent) later(() => c.classList.remove(s.fresh), 2000);
    return n;
  }
  // 새 점은 바깥에서 생겨 선에 끌려 들어온다
  function spawn() {
    const p1 = nodes[Math.floor(Math.random() * nodes.length)], p2 = nodes[Math.floor(Math.random() * nodes.length)];
    const parent = p2.kids > p1.kids ? p2 : p1;
    const a = parent.parent ? Math.atan2(parent.y - cy, parent.x - cx) + rnd(-0.6, 0.6) : rnd(0, 6.28), d = still || pre ? 12 : rnd(70, 130);
    const n = add(parent.x + Math.cos(a) * d, parent.y + Math.sin(a) * d, parent);
    link(n, parent); parent.kids++;
    heat = Math.min(1, heat + 0.08);
  }
  // 다 차면 가장 오래된 끝 점(아무도 안 붙은 점)부터 사라진다
  function prune() {
    while (nodes.length > cap) {
      const old = nodes.filter((n) => n.parent && !n.kids).sort((m, n) => m.born - n.born)[0];
      if (!old) return;
      nodes.splice(nodes.indexOf(old), 1); old.parent!.kids--;
      old.nb.forEach((o) => o.nb.splice(o.nb.indexOf(old), 1));
      const gone = links.filter((l) => l.a === old || l.b === old);
      links = links.filter((l) => !gone.includes(l));
      old.el.classList.add(s.out); gone.forEach((l) => l.el.classList.add(s.out));
      setTimeout(() => { old.el.remove(); gone.forEach((l) => l.el.remove()); }, 650);
    }
  }
  // 힘 계산. 점 수와 방금 붙은 정도(heat)에 따라 값이 매 프레임 바뀐다.
  // ponytail: 모든 쌍을 다 본다(O(n²)). 점이 수백 개를 넘으면 격자나 쿼드트리로.
  function step() {
    const n = nodes.length;
    heat *= 0.96;
    const dist = clamp(0.82 * Math.sqrt((Math.PI * rx * ry) / Math.max(n, cap * 0.6)), small ? 11 : 13, 34); // 링크 거리: 점이 늘수록 짧아진다
    const kr = 0.8 + 0.25 * heat; // 반발력: 새 점이 붙는 순간 세졌다가 가라앉는다
    const kl = 0.04 - 0.012 * heat; // 링크 장력: 붙는 순간 느슨했다가 다시 조인다
    const kc = 0.002 + 0.00003 * n; // 중심 장력: 점이 늘수록 세게 모은다
    const rr = 2 * dist, q = clamp(rx / ry, 0.7, 1.6);
    for (const a of nodes) { a.fx = (cx - a.x) * kc; a.fy = (cy - a.y) * kc * q; }
    for (let i = 0; i < n; i++) for (let j = i + 1; j < n; j++) {
      const a = nodes[i], b = nodes[j];
      let dx = b.x - a.x, dy = b.y - a.y, d = Math.hypot(dx, dy);
      const ra = rr + a.r + b.r - 5;
      if (d >= ra || a.age < 50 || b.age < 50) continue;
      if (d < 0.01) { dx = rnd(-1, 1); dy = rnd(-1, 1); d = Math.hypot(dx, dy) || 1; }
      const p = (kr * (ra - d)) / ra / d; a.fx -= dx * p; a.fy -= dy * p; b.fx += dx * p; b.fy += dy * p;
    }
    for (const l of links) {
      const { a, b } = l, dx = b.x - a.x, dy = b.y - a.y, d = Math.hypot(dx, dy) || 0.01;
      l.t = Math.min(1, l.t + 0.04);
      // 이웃이 많은 점일수록 무거워서 덜 끌려간다
      const ma = a.age < 70 ? 0.15 : 1 + a.nb.length + (a.parent ? 0 : 6), mb = b.age < 70 ? 0.15 : 1 + b.nb.length + (b.parent ? 0 : 6);
      const p = (((kl * l.t * (d - dist)) / d) * 2) / (ma + mb);
      a.fx += dx * p * mb; a.fy += dy * p * mb; b.fx -= dx * p * ma; b.fy -= dy * p * ma;
    }
    for (const a of [...nodes]) {
      const vm = a.age < 70 ? 3.4 : 6; a.vx = clamp((a.vx + a.fx) * 0.68, -vm, vm); a.vy = clamp((a.vy + a.fy) * 0.68, -vm, vm);
      if (!a.parent) { a.x = cx; a.y = cy; a.vx = a.vy = 0; continue; } // "나"는 늘 가운데
      a.x += a.vx; a.y += a.vy;
      if (++a.age > 60) { const u = (a.x - cx) / rx, v = (a.y - cy) / ry, m = Math.hypot(u, v); if (m > 1) { a.x = cx + (a.x - cx) / m; a.y = cy + (a.y - cy) / m; } }
      if (a.age !== 60) continue;
      // 자리를 잡으면 가까운 다른 점과도 이어져 그물이 된다
      nodes.filter((o) => o !== a && !a.nb.includes(o) && Math.hypot(o.x - a.x, o.y - a.y) < dist * 1.7)
        .sort((m, o) => Math.hypot(m.x - a.x, m.y - a.y) - Math.hypot(o.x - a.x, o.y - a.y)).slice(0, 2).forEach((o) => link(a, o));
      if (a.born % 6 === 0 && labels.length < 2 && !still && !pre) {
        const t: SVGTextElement & { _n?: GNode } = el("text", { class: s.text }, gT); t._n = a; labels.push(t);
        t.textContent = a.word; void svg.getBoundingClientRect(); t.classList.add(s.shown);
        later(() => { t.classList.remove(s.shown); later(() => { t.remove(); labels.splice(labels.indexOf(t), 1); }, 400); }, 1100);
      }
    }
  }
  function render() {
    for (const n of nodes) {
      const to = n.parent ? Math.min(5.5, 2.4 + 0.45 * n.kids) : 9; n.r = still ? to : n.r + (to - n.r) * 0.1;
      n.el.setAttribute("cx", f(n.x)); n.el.setAttribute("cy", f(n.y)); n.el.setAttribute("r", f(n.r));
    }
    for (const l of links) l.el.setAttribute("d", seg(l.a, l.b));
    if (hot) { tip.setAttribute("x", f(hot.x)); tip.setAttribute("y", f(hot.y - hot.r - 8)); }
    for (const t of labels) { const n = t._n!, right = n.x > cx; t.setAttribute("x", f(n.x + (right ? 9 : -9))); t.setAttribute("y", f(n.y + 4)); t.setAttribute("text-anchor", right ? "start" : "end"); }
  }
  add(cx, cy, null);
  el("text", { class: `${s.text} ${s.shown}`, x: f(cx), y: f(cy + 25), "text-anchor": "middle" }, gT).textContent = "나";
  for (let i = 0; i < cap * (still ? 0.8 : 0.6); i++) { spawn(); step(); }
  for (let i = 0; i < 300; i++) step();
  pre = false; heat = 0; render(); void svg.getBoundingClientRect();
  links.forEach((l) => { l.el.style.transition = ""; });
  nodes.forEach((n) => n.el.classList.remove(s.fresh));

  let raf = 0;
  if (!still) {
    const frame = () => { if (!alive) return; step(); render(); raf = requestAnimationFrame(frame); };
    frame();
    // 처음엔 천천히 하나씩, 많아지면 여러 개가 한꺼번에 붙는다
    let n0 = 0;
    const tick = () => {
      const n = nodes.length, full = n >= cap;
      let k = n < 14 ? 1 : Math.floor(n < 40 ? rnd(1, 3) : full ? rnd(1, 4) : rnd(1, 5));
      while (k-- > 0) spawn();
      prune();
      later(tick, full ? rnd(1100, 1800) : Math.max(220, 1100 * Math.pow(0.85, n0++)));
    };
    tick();
  }
  // 마우스를 대면 가까운 점이 커지고 이름이 뜬다. 누르면 그 이름을 알려 준다.
  const at = (ev: MouseEvent) => { const r = box.getBoundingClientRect(); return [ev.clientX - r.left, ev.clientY - r.top]; };
  function nearest(p: number[], max: number) { let best: GNode | null = null; for (const n of nodes) { const d = Math.hypot(n.x - p[0], n.y - p[1]); if (d < max) { max = d; best = n; } } return best; }
  box.onpointermove = (ev) => {
    if (ev.pointerType !== "mouse") return;
    const best = nearest(at(ev), 28), next = best && best.parent ? best : null;
    if (next === hot) return;
    hot?.el.classList.remove(s.hot); hot = next; hot?.el.classList.add(s.hot);
    tip.textContent = hot ? hot.word : ""; tip.setAttribute("text-anchor", "middle"); tip.classList.toggle(s.shown, !!hot);
    box.style.cursor = hot && onPick ? "pointer" : "";
    render();
  };
  box.onclick = (ev) => { const n = nearest(at(ev), 28); if (n && n.parent && onPick) onPick(n.word); };
  return () => { alive = false; cancelAnimationFrame(raf); timers.forEach(clearTimeout); box.onpointermove = null; box.onclick = null; };
}

/**
 * 가운데 "나"에 지식이 붙어 자라는 그래프. 높이는 감싼 쪽이 정한다.
 * 보조 기술에는 읽히지 않으므로 같은 정보를 글자로도 보여 줘야 한다.
 */
export function KnowledgeGraph({ words = SAMPLE, cap = 70, onPick }: { words?: string[]; cap?: number; onPick?: (word: string) => void }) {
  const boxRef = useRef<HTMLDivElement>(null);
  const svgRef = useRef<SVGSVGElement>(null);
  const pick = useRef(onPick);
  useEffect(() => { pick.current = onPick; });
  useEffect(() => {
    const box = boxRef.current, svg = svgRef.current;
    if (!box || !svg) return;
    let width = box.clientWidth;
    let stop = grow(box, svg, words, cap, (word) => pick.current?.(word));
    // 폭이 바뀌면 다시 그린다(높이만 바뀔 때는 그대로 둔다)
    const ro = new ResizeObserver(() => {
      if (box.clientWidth === width) return;
      width = box.clientWidth; stop(); stop = grow(box, svg, words, cap, (word) => pick.current?.(word));
    });
    ro.observe(box);
    return () => { ro.disconnect(); stop(); };
  }, [words, cap]);
  return (
    <div ref={boxRef} className={s.box} data-graph>
      <svg ref={svgRef} className={s.svg} aria-hidden="true" />
    </div>
  );
}
