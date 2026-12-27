"use client";

import { useEffect, useState, type CSSProperties, type RefObject } from "react";
import { FONTS, LINE, linesOf, loadFontNames, TEXT_WIDTH, textStyle, WIDTH, type FontId, type Item, type TextLook } from "@/lib/story";
import { Glyph } from "./Glyph";
import { Carousel, Palette, SizeSlider } from "./StoryTools";
import s from "./storyEditor.module.css";

export type TextItem = Extract<Item, { kind: "text" }>;
export const MIN_SIZE = 46, MAX_SIZE = 240;
const MAX_LENGTH = 200;
const ALIGN = { center: ["left", "가운데"], left: ["right", "왼쪽"], right: ["center", "오른쪽"] } as const;
const BOXES = ["없음", "맞춤 배경", "글자색 배경"];

/** 글자 칸의 줄을 읽어 그릴 것을 만든다. 칸(room)보다 길면 들어갈 때까지 줄인다. 단위는 스토리 사진의 칸이다 */
export function layText(root: HTMLElement, draft: TextItem, scale: number, room: { top: number; height: number }): TextItem {
  const [mirror, area] = root.children as unknown as [HTMLElement, HTMLElement];
  let size = draft.size, lines: string[] = [];
  for (; ; size *= 0.94) {
    mirror.style.fontSize = `${size * scale}px`;
    lines = linesOf(mirror);
    if (lines.length * size * LINE <= room.height || size < 24) break;
  }
  const item = { ...draft, size, lines }, height = lines.length * size * LINE, y = room.top + room.height / 2;
  area.style.fontSize = mirror.style.fontSize;
  area.style.height = `${height * scale}px`;
  area.style.top = `${(y - height / 2) * scale}px`;
  return { ...item, x: WIDTH / 2, y, scale: 1, angle: 0 };
}

/** 글자 쓰기. 보이는 글자는 사진 위에 그린 것이고, 입력 칸은 같은 자리에 글자 없이 커서만 보인다 */
export function StoryText({ root, draft, scale, covered, onChange, onDropper }: { root: RefObject<HTMLDivElement | null>; draft: TextItem; scale: number; /** 도구 막대를 자판 위로 올릴 높이(px) */ covered: number; onChange: (draft: TextItem) => void; onDropper: () => void }) {
  const [panel, setPanel] = useState<"font" | "color">("font"), [named, setNamed] = useState(false);
  // 고칠 때 커서가 글의 끝에서 시작한다
  useEffect(() => { const area = root.current?.querySelector("textarea"); area?.setSelectionRange(area.value.length, area.value.length); }, [root]);
  useEffect(() => { loadFontNames().then(() => setNamed(true), () => {}); }, []);
  const set = (next: Partial<TextLook>) => onChange({ ...draft, ...next });
  const style: CSSProperties = { ...textStyle(draft.font), width: TEXT_WIDTH * scale, textAlign: draft.align };
  // 누르는 동안 자판이 내려가지 않게 초점을 가져가지 않는다
  const keep = (e: React.MouseEvent) => { if ((e.target as Element).tagName !== "INPUT") e.preventDefault(); };
  return (
    <>
      <div ref={root}>
        <div className={s.mirror} style={style} aria-hidden="true">{draft.text.split("\n").map((it, i) => <div key={i}>{it}</div>)}</div>
        <textarea className={s.typing} style={style} autoFocus aria-label="사진에 얹을 글자" maxLength={MAX_LENGTH} value={draft.text} autoComplete="off" spellCheck={false} onChange={(e) => set({ text: e.target.value })} />
      </div>
      <SizeSlider label="글자 크기" min={MIN_SIZE} max={MAX_SIZE} value={draft.size} raised={covered > 0} onChange={(size) => set({ size })} />
      <div className={s.textBars} style={covered ? { bottom: covered - 34.5 + 8 } : undefined} onMouseDown={keep}>
        {panel === "font"
          ? <Carousel<FontId> label="글꼴" className={s.fonts} value={draft.font} onChange={(font) => set({ font })} options={FONTS.map(({ id, name }) => ({ id, name, node: <span style={named ? { fontFamily: `"story-${id}-name"` } : undefined}>{name}</span> }))} />
          : <Palette value={draft.color} onPick={(color) => set({ color })} onDropper={onDropper} />}
        <div className={s.textBar} role="group" aria-label="글자 꾸미기">
          <button type="button" aria-label="글꼴" aria-pressed={panel === "font"} onClick={() => setPanel("font")}><b aria-hidden="true">Aa</b></button>
          <button type="button" aria-label="글자색" aria-pressed={panel === "color"} onClick={() => setPanel("color")}><i className={s.wheel} /></button>
          <button type="button" aria-label={`정렬, 지금은 ${ALIGN[draft.align][1]}`} onClick={() => set({ align: ALIGN[draft.align][0] })}><Glyph name={draft.align} size={22} /></button>
          <button type="button" aria-label={`글자 배경, 지금은 ${BOXES[draft.box]}`} onClick={() => set({ box: ((draft.box + 1) % 3) as TextLook["box"] })}><i className={s.boxed} data-box={draft.box}>A</i></button>
        </div>
      </div>
    </>
  );
}
