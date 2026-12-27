"use client";

/* eslint-disable @next/next/no-img-element -- 우리 API가 준 사진이라 Next 이미지 서버를 거치지 않는다 */
import { useEffect, useLayoutEffect, useRef, useState } from "react";
import { Icon } from "@/components/Icon";
import type { UploadedImage } from "@/lib/api";
import n from "./item.module.css";

type Photos = { title: string; images: UploadedImage[] };
const pageOf = (el: HTMLElement) => Math.round(el.scrollLeft / el.clientWidth);
const turnTo = (el: HTMLElement | null, page: number) => el?.scrollTo({ left: page * el.clientWidth, behavior: "instant" });

/** 글의 사진. 휴대폰은 화면 폭으로 한 장씩 넘기고, 넓은 화면은 큰 사진 아래에서 골라 본다. 누르면 화면 안에서 크게 연다. */
export function Gallery({ title, images }: Photos) {
  const [at, setAt] = useState(0), [open, setOpen] = useState(false), strip = useRef<HTMLUListElement>(null);
  const photo = (it: UploadedImage, i: number) => <button type="button" className={n.shot} aria-label={`${title} 사진 ${i + 1} 크게 보기`} onClick={() => { setAt(i); setOpen(true); }}><img src={it.url} alt="" /></button>;
  return (
    <div className={n.gallery}>
      <ul ref={strip} className={n.strip} aria-label="사진" onScroll={(e) => setAt(pageOf(e.currentTarget))}>{images.map((it, i) => <li key={it.id}>{photo(it, i)}</li>)}</ul>
      <div className={n.stage}>{photo(images[at], at)}</div>
      {images.length > 1 ? (
        <>
          <span className={n.number} aria-hidden="true">{at + 1} / {images.length}</span>
          <div className={n.picks} role="group" aria-label="사진 고르기">{images.map((it, i) => <button key={it.id} type="button" aria-pressed={i === at} aria-label={`사진 ${i + 1} 보기`} onClick={() => setAt(i)}><img src={it.url} alt="" /></button>)}</div>
        </>
      ) : null}
      {open ? <Viewer title={title} images={images} from={at} onClose={(last) => { setOpen(false); setAt(last); turnTo(strip.current, last); }} /> : null}
    </div>
  );
}

/** 사진 크게 보기. 옆으로 밀거나 화살표 키로 넘기고, Esc로 닫는다. onClose에는 마지막에 본 사진을 준다. */
function Viewer({ title, images, from, onClose }: Photos & { from: number; onClose: (last: number) => void }) {
  const dialog = useRef<HTMLDialogElement>(null), strip = useRef<HTMLUListElement>(null), [at, setAt] = useState(from);
  useLayoutEffect(() => {
    if (!dialog.current?.open) dialog.current?.showModal();
    turnTo(strip.current, from);
  }, [from]);
  useEffect(() => {
    const onKey = (e: KeyboardEvent) => {
      const step = { ArrowLeft: -1, ArrowRight: 1 }[e.key];
      if (!step || !strip.current) return;
      e.preventDefault();
      turnTo(strip.current, pageOf(strip.current) + step);
    };
    window.addEventListener("keydown", onKey);
    return () => window.removeEventListener("keydown", onKey);
  }, []);
  return (
    <dialog ref={dialog} className={n.viewer} aria-label={`${title} 사진`} onClose={() => onClose(at)}>
      <button type="button" aria-label="닫기" onClick={() => dialog.current?.close()}><Icon name="no" size={32} /></button>
      <ul ref={strip} onScroll={(e) => setAt(pageOf(e.currentTarget))}>{images.map((it, i) => <li key={it.id}><img src={it.url} alt={`${title} 사진 ${i + 1}`} /></li>)}</ul>
      {images.length > 1 ? (
        <>
          <button type="button" aria-label="이전 사진" disabled={at === 0} onClick={() => turnTo(strip.current, at - 1)}><Icon name="left" size={28} /></button>
          <button type="button" aria-label="다음 사진" disabled={at === images.length - 1} onClick={() => turnTo(strip.current, at + 1)}><Icon name="next" size={28} /></button>
          <p className={n.number} aria-live="polite">{at + 1} / {images.length}</p>
        </>
      ) : null}
    </dialog>
  );
}
