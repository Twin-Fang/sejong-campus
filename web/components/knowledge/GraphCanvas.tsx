"use client";

import { useEffect, useLayoutEffect, useRef, useState } from "react";
import { layout, type Box, type Hub, type Leaf, type Point, type Shape } from "@/lib/knowledge";
import { interestIcon } from "@/lib/interests";
import s from "./graph.module.css";

const PAD = 4;
// 이보다 좁으면 그물에서 공지 이름을 감추고 고른 것만 보인다
const TINY_WIDTH = 600;

function boxOf(g: SVGGElement): Box {
  let l = 0, r = 0, t = 0, b = 0;
  for (const e of g.querySelectorAll<SVGGraphicsElement>("[data-size]")) {
    if (getComputedStyle(e).display === "none") continue;
    const x = e.getBBox();
    l = Math.min(l, x.x); r = Math.max(r, x.x + x.width); t = Math.min(t, x.y); b = Math.max(b, x.y + x.height);
  }
  return { l: l - PAD, r: r + PAD, t: t - PAD, b: b + PAD };
}

type Props = {
  hubs: Hub[]; leaves: Leaf[]; closed: ReadonlySet<string>; shape: Shape; zoom: number;
  selected: string | null; sheetOpen: boolean;
  describe: (leaf: Leaf) => string;
  onPick: (id: string | null) => void; onZoom: (factor: number) => void;
};

/** 내 브레인 그래프. 그리는 것은 React가 하고, 자리는 그린 뒤 크기를 재서 직접 옮긴다. */
export function GraphCanvas({ hubs, leaves, closed, shape, zoom, selected, sheetOpen, describe, onPick, onZoom }: Props) {
  const svg = useRef<SVGSVGElement>(null), world = useRef<SVGGElement>(null);
  // bend는 선이 휜 정도: 그물은 0(곧은 선), 갈래는 1
  const at = useRef(new Map<string, Point>()), bend = useRef(shape === "col" ? 1 : 0), frame = useRef(0);
  const pan = useRef<Point>({ x: 0, y: 0 }), center = useRef<Point>({ x: 0, y: 0 });
  const [size, setSize] = useState({ w: 0, h: 0 });
  const [hover, setHover] = useState<string | null>(null);
  const tiny = shape === "net" && size.w < TINY_WIDTH;

  const place = () => { if (world.current) world.current.style.transform = `translate(${center.current.x + pan.current.x}px, ${center.current.y + pan.current.y}px)`; };

  useEffect(() => {
    const el = svg.current!;
    const watch = new ResizeObserver(([entry]) => setSize({ w: Math.round(entry.contentRect.width), h: Math.round(entry.contentRect.height) }));
    watch.observe(el);
    return () => watch.disconnect();
  }, []);
  // 휠은 화면이 같이 내려가지 않게 passive를 끄고 직접 단다
  useEffect(() => {
    const el = svg.current!;
    const wheel = (e: WheelEvent) => { e.preventDefault(); onZoom(Math.exp(-e.deltaY * 0.0015)); };
    el.addEventListener("wheel", wheel, { passive: false });
    return () => el.removeEventListener("wheel", wheel);
  }, [onZoom]);

  // 보는 기준이나 모양이 바뀌면 끌어 옮긴 자리를 되돌린다
  const view = `${shape}:${hubs.map((h) => h.id).join()}`;
  useLayoutEffect(() => { pan.current = { x: 0, y: 0 }; }, [view]);

  useLayoutEffect(() => {
    if (!size.w || !svg.current) return;
    const nodes = [...svg.current.querySelectorAll<SVGGElement>("g[data-id]")];
    const box = Object.fromEntries(nodes.map((g) => [g.dataset.id!, boxOf(g)]));
    const area = { x: 2, y: 2, w: size.w - 4, h: size.h - 4 };
    const to = layout(shape, { hubs, leafIds: leaves.map((l) => l.id), box, area, zoom });
    // 휴대폰에서 시트가 열리면 고른 점을 남은 영역 가운데로 옮긴다. 갈래는 폭에 맞춰 놓으므로 위아래로만 옮긴다
    const chosen = sheetOpen && selected ? to[selected] : undefined;
    center.current = chosen ? { x: shape === "col" ? 0 : size.w / 2 - chosen.x, y: size.h / 2 - chosen.y } : { x: 0, y: 0 };
    place();

    const edges = [...svg.current.querySelectorAll<SVGPathElement>("path[data-from]")];
    const still = matchMedia("(prefers-reduced-motion: reduce)").matches;
    for (const id in to) if (!at.current.has(id)) at.current.set(id, { ...(at.current.get("me") ?? to.me) });
    const step = () => {
      let far = 0;
      bend.current += ((shape === "col" ? 1 : 0) - bend.current) * (still ? 1 : 0.16);
      for (const g of nodes) {
        const p = at.current.get(g.dataset.id!)!, t = to[g.dataset.id!];
        if (!t) continue;
        p.x += (t.x - p.x) * (still ? 1 : 0.16); p.y += (t.y - p.y) * (still ? 1 : 0.16);
        far = Math.max(far, Math.abs(t.x - p.x) + Math.abs(t.y - p.y));
        g.setAttribute("transform", `translate(${p.x.toFixed(1)},${p.y.toFixed(1)})`);
      }
      for (const e of edges) {
        const a = at.current.get(e.dataset.from!)!, b = at.current.get(e.dataset.to!)!, mid = (a.x + b.x) / 2, my = (a.y + b.y) / 2, lean = ((b.y - a.y) / 2) * bend.current;
        e.setAttribute("d", `M${a.x},${a.y}C${mid},${my - lean} ${mid},${my + lean} ${b.x},${b.y}`);
      }
      if (far > 0.5) frame.current = requestAnimationFrame(step);
    };
    step();
    return () => cancelAnimationFrame(frame.current);
  }, [hubs, leaves, shape, zoom, size, selected, sheetOpen]);

  function drag(e: React.PointerEvent<SVGSVGElement>) {
    const start = { x: e.clientX, y: e.clientY, px: pan.current.x, py: pan.current.y };
    const empty = !(e.target as Element).closest("g[data-id]");
    let moved = false;
    const move = (m: PointerEvent) => {
      const dx = m.clientX - start.x, dy = m.clientY - start.y;
      moved ||= Math.abs(dx) + Math.abs(dy) > 5;
      if (!moved) return;
      world.current!.dataset.drag = "";
      pan.current = { x: start.px + dx, y: start.py + dy };
      place();
    };
    const up = () => {
      removeEventListener("pointermove", move); removeEventListener("pointerup", up); removeEventListener("pointercancel", up);
      delete world.current?.dataset.drag;
      if (!moved && empty) onPick(null);
    };
    addEventListener("pointermove", move); addEventListener("pointerup", up); addEventListener("pointercancel", up);
  }

  // 고르거나 올려놓은 점과 이어진 것만 남기고 흐리게
  const focus = hover ?? selected;
  const near = new Set<string>();
  if (focus) {
    for (const h of hubs) if (h.id === focus || h.ids.includes(focus)) { near.add(h.id); near.add(focus); if (h.id === focus) h.ids.forEach((id) => near.add(id)); }
    if (near.size) near.add("me");
  }
  const dim = (id: string) => (near.size > 0 && !near.has(id) ? s.dim : "");
  const lit = (from: string, to: string) => near.size > 0 && near.has(from) && near.has(to) && (from === focus || to === focus || from === "me");

  const press = (id: string, label: string) => ({
    "data-id": id, tabIndex: 0, role: "button", "aria-label": label, "aria-pressed": selected === id,
    onClick: () => onPick(id),
    onKeyDown: (e: React.KeyboardEvent) => { if (e.key === "Enter" || e.key === " ") { e.preventDefault(); onPick(id); } },
    onPointerEnter: (e: React.PointerEvent) => { if (e.pointerType === "mouse") setHover(id); },
    onPointerLeave: () => setHover(null),
  });
  const edge = (from: string, to: string, dash?: boolean) => (
    <path key={`${from}>${to}`} data-from={from} data-to={to} className={`${s.edge} ${dash ? s.dash : ""} ${near.size > 0 ? (lit(from, to) ? s.on : s.dim) : ""}`} />
  );

  return (
    <svg ref={svg} className={s.stage} role="group" aria-label="내 브레인 그래프" data-shape={shape} data-tiny={tiny ? "" : undefined} data-short={size.h < 460 ? "" : undefined} onPointerDown={drag}>
      {/* 크기를 재기 전에는 점이 왼쪽 위에 몰려 있어 감춘다 */}
      <g ref={world} className={s.world} visibility={size.w ? undefined : "hidden"}>
        {hubs.map((h) => edge("me", h.id, h.dash))}
        {hubs.flatMap((h) => h.ids.map((id) => edge(h.id, id)))}
        {hubs.map((h) => (
          <g key={h.id} className={`${s.node} ${s.hub} ${h.dash ? s.dashed : ""} ${h.on ? s.lit : ""} ${selected === h.id ? s.sel : ""} ${dim(h.id)}`} {...press(h.id, `${h.label} ${h.ids.length}건`)}>
            <circle className={s.hit} r={36} />
            <circle className={s.bg} data-size="" r={23} />
            {h.id.startsWith("cat-") && interestIcon(h.id.slice(4)) ? (
              <image className={s.art} href={`/icons/category/${h.id.slice(4).toLowerCase()}.svg`} x={-13} y={-13} width={26} height={26} />
            ) : <path className={s.glyph} d={h.icon} transform="translate(-13.2,-13.2) scale(1.1)" />}
            <text data-size="" y={42}>{h.label}</text>
            {h.sub ? <text data-size="" className={s.sub} y={58}>{h.sub}</text> : null}
          </g>
        ))}
        {leaves.map((l) => (
          <g key={l.id} className={`${s.node} ${s.leaf} ${selected === l.id ? s.sel : ""} ${dim(l.id)}`} data-kind={l.kind} data-closed={closed.has(l.id) ? "" : undefined} {...press(l.id, describe(l))}>
            {l.fresh && !closed.has(l.id) ? <circle className={s.ring} r={12} /> : null}
            <circle className={s.hit} r={20} />
            <circle className={s.dot} data-size="" r={7} />
            <text data-size="" {...(shape === "col" ? { x: 18, y: 5 } : { y: 27 })}>{l.short}</text>
          </g>
        ))}
        <g className={`${s.node} ${s.me}`} data-id="me" onClick={() => onPick(null)}>
          <circle data-size="" r={28} />
          <text y={6}>나</text>
        </g>
      </g>
    </svg>
  );
}
