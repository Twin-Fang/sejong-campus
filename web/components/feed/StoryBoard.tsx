"use client";

import { useRef, useState, type Dispatch, type ReactNode, type RefObject, type SetStateAction } from "react";
import { HEIGHT, layered, sizeOf, WIDTH, type Art, type Item, type Placed } from "@/lib/story";
import { hostOf, STICKER_NAME } from "@/lib/storySticker";
import { Glyph } from "./Glyph";
import s from "./storyEditor.module.css";

/** 이만큼(px) 움직이기 전에는 누른 것으로 본다 */
const SLOP = 6;
const STEP = 12, TURN = Math.PI / 36, GROW = 1.08;
/** 휴지통의 가운데가 판의 아래에서 떨어진 거리와, 버려지는 거리(px) */
const BIN = 39.5, NEAR = 46;
const clamp = (value: number, min: number, max: number) => Math.min(max, Math.max(min, value));
/** 손가락으로 돌리다 바로 선 근처면 바로 세운다 */
const straighten = (angle: number) => (Math.abs(angle - Math.round(angle / (Math.PI / 2)) * (Math.PI / 2)) < 0.05 ? Math.round(angle / (Math.PI / 2)) * (Math.PI / 2) : angle);

const NAMES = { text: "글자", emoji: "이모지", character: "캐릭터", time: "시각", date: "날짜", photo: "사진", frame: "프레임" };
const nameOf = (it: Item) => it.kind === "sticker" ? `${STICKER_NAME[it.type]} ${it.name || it.text || it.emoji || (it.url && hostOf(it.url))}`.trim() : `${NAMES[it.kind]} ${it.kind === "text" ? it.text : it.kind === "emoji" ? it.value : it.kind === "frame" ? it.caption : ""}`.trim();

type Point = { x: number; y: number };
const PHOTO = "photo";

/** 사진 판에서 얹은 것과 사진을 끌고, 두 손가락이나 모서리 손잡이로 키우고 돌린다. 끌어서 휴지통에 놓으면 지운다 */
export function StoryBoard({ art, setArt, scale, canvas, still, movable, onTap, onDrag, children }: {
  art: Art;
  setArt: Dispatch<SetStateAction<Art>>;
  /** 스토리 사진의 한 칸이 화면에서 몇 px인지 */
  scale: number;
  canvas: RefObject<HTMLCanvasElement | null>;
  /** 다른 도구를 쓰는 중이라 얹은 것을 만지지 않는다 */
  still: boolean;
  /** 사진을 손가락 하나로 옮긴다 */
  movable: boolean;
  /** 누른 것. 빈 자리면 null이다 */
  onTap: (item: Item | null) => void;
  onDrag: (dragging: { id: string; over: boolean } | null) => void;
  children?: ReactNode;
}) {
  const fingers = useRef(new Map<number, Point>()), target = useRef(PHOTO), moved = useRef(false), over = useRef(false);
  const now = useRef<Placed>(art.photo), start = useRef<{ placed: Placed; points: Point[] }>({ placed: art.photo, points: [] });
  const [turning, setTurning] = useState(false);

  function place(id: string, next: Placed) {
    const photo = id === PHOTO, item = art.items.find((it) => it.id === id), sticker = item?.kind === "sticker", [w, h] = sticker ? sizeOf(item) : [1, 1];
    // 답하는 스티커는 누를 수 있게 너무 작아지지 않고, 서버가 받는 크기인 사진보다 커지지 않는다
    const min = photo ? 0.2 : sticker ? 0.5 : 0.15, max = photo ? 4 : sticker ? Math.min(WIDTH / w, HEIGHT / h) : 8;
    const placed = { x: clamp(next.x, 0, WIDTH), y: clamp(next.y, 0, HEIGHT), scale: clamp(next.scale, min, max), angle: next.angle };
    now.current = placed;
    setArt((it) => (photo ? { ...it, photo: placed } : { ...it, items: it.items.map((one) => (one.id === id ? { ...one, ...placed } : one)) }));
  }
  const remove = (id: string) => setArt((it) => ({ ...it, items: it.items.filter((one) => one.id !== id) }));
  const placedOf = (id: string): Placed => art.items.find((it) => it.id === id) ?? art.photo;
  const restart = () => { start.current = { placed: now.current, points: [...fingers.current.values()] }; };

  function down(e: React.PointerEvent<HTMLDivElement>) {
    if (still || e.button) return;
    const id = (e.target as Element).closest<HTMLElement>("[data-item]")?.dataset.item;
    if (!fingers.current.size) { target.current = movable ? PHOTO : id ?? PHOTO; moved.current = false; now.current = placedOf(target.current); }
    // 두 손가락 가운데 하나라도 얹은 것 위에 있으면 그것을 키운다
    else if (id && target.current === PHOTO && !movable && !moved.current) { target.current = id; now.current = placedOf(id); }
    e.currentTarget.setPointerCapture(e.pointerId);
    fingers.current.set(e.pointerId, { x: e.clientX, y: e.clientY });
    restart();
  }
  function move(e: React.PointerEvent<HTMLDivElement>) {
    if (!fingers.current.has(e.pointerId)) return;
    fingers.current.set(e.pointerId, { x: e.clientX, y: e.clientY });
    const [a, b] = start.current.points, [c, d] = [...fingers.current.values()], id = target.current, { placed } = start.current;
    if (!moved.current && Math.hypot(c.x - a.x, c.y - a.y) < SLOP && (!b || Math.hypot(d.x - b.x, d.y - b.y) < SLOP)) return;
    if (!b && id === PHOTO && !movable) { moved.current = true; return; }
    if (!moved.current && id !== PHOTO) setArt((it) => ({ ...it, items: [...it.items.filter((one) => one.id !== id), ...it.items.filter((one) => one.id === id)] }));
    moved.current = true;
    const box = e.currentTarget.getBoundingClientRect();
    if (b) {
      const from = { x: (a.x + b.x) / 2, y: (a.y + b.y) / 2 }, to = { x: (c.x + d.x) / 2, y: (c.y + d.y) / 2 };
      const grow = Math.hypot(c.x - d.x, c.y - d.y) / Math.max(1, Math.hypot(a.x - b.x, a.y - b.y)), turn = Math.atan2(d.y - c.y, d.x - c.x) - Math.atan2(b.y - a.y, b.x - a.x);
      // 두 손가락의 가운데를 축으로 키우고 돌린다
      const dx = placed.x - (from.x - box.left) / scale, dy = placed.y - (from.y - box.top) / scale;
      place(id, { x: (to.x - box.left) / scale + (dx * Math.cos(turn) - dy * Math.sin(turn)) * grow, y: (to.y - box.top) / scale + (dx * Math.sin(turn) + dy * Math.cos(turn)) * grow, scale: placed.scale * grow, angle: straighten(placed.angle + turn) });
    } else place(id, { ...placed, x: placed.x + (c.x - a.x) / scale, y: placed.y + (c.y - a.y) / scale });
    if (id === PHOTO) return;
    over.current = !b && Math.hypot(c.x - box.left - box.width / 2, c.y - (box.bottom - BIN)) < NEAR;
    onDrag({ id, over: over.current });
  }
  function up(e: React.PointerEvent) {
    if (!fingers.current.delete(e.pointerId)) return;
    if (fingers.current.size) return restart();
    const id = target.current;
    if (!moved.current && e.type === "pointerup") onTap(art.items.find((it) => it.id === id) ?? null);
    else if (over.current) remove(id);
    over.current = false;
    onDrag(null);
  }
  function key(e: React.KeyboardEvent, id: string) {
    const it = placedOf(id), step = e.shiftKey ? STEP * 6 : STEP;
    const next: Partial<Placed> | undefined = { ArrowLeft: { x: it.x - step }, ArrowRight: { x: it.x + step }, ArrowUp: { y: it.y - step }, ArrowDown: { y: it.y + step }, "+": { scale: it.scale * GROW }, "=": { scale: it.scale * GROW }, "-": { scale: it.scale / GROW }, "[": { angle: it.angle - TURN }, "]": { angle: it.angle + TURN } }[e.key];
    if (next) place(id, { ...it, ...next });
    else if (id !== PHOTO && (e.key === "Delete" || e.key === "Backspace")) { canvas.current?.parentElement?.focus(); remove(id); }
    else return;
    e.preventDefault();
  }
  /** 모서리 손잡이. 가운데에서 떨어진 거리와 방향으로 크기와 기울기를 정한다 */
  function handle(it: Item) {
    const pull = (e: React.PointerEvent) => {
      const box = canvas.current!.getBoundingClientRect(), x = (e.clientX - box.left) / scale - it.x, y = (e.clientY - box.top) / scale - it.y;
      return { far: Math.hypot(x, y), angle: Math.atan2(y, x) };
    };
    const [w, h] = sizeOf(it);
    return <span aria-hidden="true" onPointerDown={(e) => { e.stopPropagation(); e.currentTarget.setPointerCapture(e.pointerId); setTurning(true); }} onPointerMove={(e) => { if (!turning) return; const { far, angle } = pull(e); place(it.id, { ...it, scale: far / Math.hypot(w / 2, h / 2), angle: straighten(angle - Math.atan2(h, w)) }); }} onPointerUp={() => setTurning(false)} onPointerCancel={() => setTurning(false)} />;
  }
  return (
    <div className={s.sheetOfPhoto} tabIndex={-1} onPointerDown={down} onPointerMove={move} onPointerUp={up} onPointerCancel={up}>
      <canvas ref={canvas} width={WIDTH} height={HEIGHT} aria-hidden="true" />
      {still ? null : (
        <>
          <button type="button" className={s.photoSpot} aria-label="사진" aria-describedby="story-keys" onKeyDown={(e) => key(e, PHOTO)} onClick={(e) => { if (!e.detail) onTap(null); }} />
          {movable ? null : layered(art.items).map((it) => {
            const [w, h] = sizeOf(it), width = Math.max(w * it.scale * scale, 24), height = Math.max(h * it.scale * scale, 24);
            return (
              <div key={it.id} className={s.item} data-item={it.id} style={{ left: it.x * scale - width / 2, top: it.y * scale - height / 2, width, height, rotate: `${it.angle}rad` }}>
                <button type="button" aria-label={nameOf(it)} aria-describedby="story-keys" onKeyDown={(e) => key(e, it.id)} onClick={(e) => { if (!e.detail) onTap(it); }} />
                {handle(it)}
              </div>
            );
          })}
          <span id="story-keys" hidden>화살표로 옮기고, 더하기와 빼기로 크기를 바꾸고, 대괄호로 돌려요. 얹은 것은 Delete로 지우고 Enter로 고쳐요.</span>
        </>
      )}
      {children}
    </div>
  );
}

/** 끄는 동안 보이는 것: 보는 사람 화면에서 가려질 자리와 휴지통 */
export function DragGuide({ name, face, say, over }: { name: string; face: ReactNode; say: string; over: boolean }) {
  return (
    <div className={s.ghost} aria-hidden="true">
      <i className={s.ghostBar} />
      <p className={s.ghostTop}>{face}<b>{name}</b><Glyph name="more" /><Glyph name="close" size={20} /></p>
      <p className={s.ghostSay}>{say || "한마디가 보이는 자리"}</p>
      <p className={s.binText}>여기에 놓으면 지워요</p>
      <span className={s.bin} data-over={over || undefined}><Glyph name="bin" size={20} /></span>
    </div>
  );
}
