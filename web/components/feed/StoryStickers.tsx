"use client";

import { useEffect, useRef, type CSSProperties, type RefObject } from "react";
import type { AvatarCode, StickerType } from "@/lib/api";
import { CAPTION, sizeOf, textStyle, type Item } from "@/lib/story";
import { Glyph } from "./Glyph";
import s from "./storyEditor.module.css";

const CHARACTERS: AvatarCode[] = ["S", "E", "J", "O", "N", "G", "GATE"];
export const EMOJIS = ["😀", "😂", "🥹", "😍", "😘", "😎", "🤩", "🥳", "😴", "😭", "😡", "😱", "🤔", "🫠", "🤗", "🙏", "👍", "👏", "🙌", "💪", "🤞", "✌️", "👀", "💯", "❤️", "💔", "💕", "✨", "⭐", "🔥", "🎉", "🎂", "🎓", "📚", "✏️", "💻", "☕", "🍜", "🍗", "🍺", "⚽", "🎧", "🎮", "🌸", "🌧️", "❄️", "🌙", "🐶"];
export type Pick = { kind: "photo" | "frame" | "time" | "date" } | { kind: "character"; code: AvatarCode } | { kind: "emoji"; value: string } | { kind: "sticker"; type: StickerType };
const PILLS = [["photo", "사진", "picture", "#1fb141"], ["frame", "프레임", "frame", "#ff8503"], ["time", "시각", "clock", "#7b3ff2"], ["date", "날짜", "day", "#e40068"]] as const;

const ASKS = [["MENTION", "언급", "at", "#ff6a00"], ["LINK", "링크", "link", "#029af7"], ["QUESTION", "질문", "ask", "#b400c1"], ["POLL", "설문", "bars", "#e40068"]] as const;

/** 아래에서 올라오는 스티커 판. 단체의 스토리에는 언급이 없다. 밖을 누르거나 Esc로 닫는다 */
export function StickerSheet({ official, onPick, onClose }: { official: boolean; onPick: (pick: Pick) => void; onClose: () => void }) {
  const ref = useRef<HTMLDivElement>(null);
  useEffect(() => ref.current?.focus(), []);
  return (
    <div className={s.sheetOver} onClick={(e) => { if (e.target === e.currentTarget) onClose(); }}>
      <div ref={ref} className={s.sheet} role="dialog" aria-label="스티커" tabIndex={-1}>
        <button type="button" className={s.grip} aria-label="스티커 닫기" onClick={onClose} />
        <div className={s.pills}>
          {ASKS.map(([type, name, glyph, color]) => (official && type === "MENTION" ? null : <button key={type} type="button" onClick={() => onPick({ kind: "sticker", type })}><i style={{ color }}><Glyph name={glyph} size={20} /></i>{name}</button>))}
          <button type="button" data-round="" aria-label="공감" onClick={() => onPick({ kind: "sticker", type: "REACTION" })}><i>😍</i></button>
          <button type="button" aria-label="이모지 막대" onClick={() => onPick({ kind: "sticker", type: "SLIDER" })}><i>😍</i><i className={s.stripe} /></button>
          {PILLS.map(([kind, name, glyph, color]) => <button key={kind} type="button" onClick={() => onPick({ kind })}><i style={{ color }}><Glyph name={glyph} size={20} /></i>{name}</button>)}
        </div>
        <h3>캐릭터</h3>
        {/* eslint-disable-next-line @next/next/no-img-element -- 크기를 맞춰 둔 정적 그림이다 */}
        <div className={s.characters}>{CHARACTERS.map((code) => <button key={code} type="button" onClick={() => onPick({ kind: "character", code })}><img src={`/story/characters/${code}.webp`} alt={`${code === "GATE" ? "정문" : code} 캐릭터`} width={72} height={72} /></button>)}</div>
        <h3>이모지</h3>
        <div className={s.emojis}>{EMOJIS.map((value) => <button key={value} type="button" onClick={() => onPick({ kind: "emoji", value })}>{value}</button>)}</div>
      </div>
    </div>
  );
}

/** 프레임 아래에 글을 쓰는 칸. 글은 사진 위에 그린 것이 보이고 여기는 커서만 보인다 */
export function FrameCaption({ root, draft, scale, onChange, onDone }: { root: RefObject<HTMLDivElement | null>; draft: Extract<Item, { kind: "frame" }>; scale: number; onChange: (draft: Item) => void; onDone: () => void }) {
  const [w, h] = sizeOf(draft), size = 16;
  // iPhone은 글자가 16px보다 작은 칸을 누르면 화면을 키워서, 16px로 두고 통째로 줄인다
  const style: CSSProperties = { ...textStyle("basic"), left: (draft.x - w / 2 + CAPTION.left) * scale, top: (draft.y - h / 2 + CAPTION.top) * scale, width: (CAPTION.width / CAPTION.size) * size, fontSize: size, height: size * 1.25, transform: `scale(${(CAPTION.size * scale) / size})` };
  return <div ref={root}><input className={s.caption} style={style} autoFocus aria-label="프레임에 쓸 글" placeholder="글 쓰기..." maxLength={CAPTION.max} autoComplete="off" value={draft.caption} onChange={(e) => onChange({ ...draft, caption: e.target.value })} onKeyDown={(e) => { if (e.key === "Enter" && !e.nativeEvent.isComposing) { e.preventDefault(); onDone(); } }} /></div>;
}
