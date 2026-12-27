"use client";

import { useState } from "react";
import { CENTER, FILTERS, shrink, tint, type Art } from "@/lib/story";
import { Carousel, Palette, SizeSlider } from "./StoryTools";
import s from "./storyEditor.module.css";

/** 색 필터 고르기. 닫기를 누르면 들어오기 전의 필터로 돌아간다 */
export function StoryFilter({ image, value, onChange, onDone }: { image: HTMLImageElement; value: string; onChange: (filter: string) => void; onDone: () => void }) {
  const [before] = useState(value), [samples] = useState(() => FILTERS.map(({ id, name }) => ({ id, name, url: tint(shrink(image, 220), id).toDataURL("image/jpeg", 0.8) })));
  return (
    <>
      <button type="button" className={s.act} data-side="left" onClick={() => { onChange(before); onDone(); }}>닫기</button>
      <button type="button" className={s.act} data-side="right" onClick={onDone}>완료</button>
      <p className={s.filterName} role="status">{FILTERS.find((it) => it.id === value)!.name}</p>
      <Carousel label="필터" className={s.filters} value={value} onChange={onChange} options={samples.map(({ id, name, url }) => ({ id, name, node: <i style={{ backgroundImage: `url(${url})` }} /> }))} />
    </>
  );
}

/** 배경색. 사진을 줄이거나 옮기면 뒤에 보인다 */
export function StoryBackground({ art, onChange, onDone, onDropper }: { art: Art; onChange: (next: Partial<Art>) => void; onDone: () => void; onDropper: () => void }) {
  const { photo, background } = art, moved = background !== null || photo !== CENTER;
  return (
    <>
      {moved ? <button type="button" className={s.act} data-side="left" onClick={() => onChange({ photo: CENTER, background: null })}>처음대로</button> : null}
      <button type="button" className={s.act} data-side="right" onClick={onDone}>완료</button>
      {photo.scale < 1 ? null : <p className={s.guide}>사진을 줄이면 배경색이 보여요</p>}
      <SizeSlider label="사진 크기" min={0.2} max={2} step={0.01} value={photo.scale} onChange={(scale) => onChange({ photo: { ...photo, scale } })} />
      <div className={s.under}><Palette value={background} onPick={(color) => onChange(paint(art, color))} onDropper={onDropper} /></div>
    </>
  );
}
/** 사진이 판을 다 덮고 있으면 고른 색이 보이게 조금 줄인다 */
export const paint = ({ photo }: Art, color: string): Partial<Art> => ({ background: color, photo: photo.scale < 1 ? photo : { ...photo, scale: 0.8 } });
