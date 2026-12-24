"use client";

/* eslint-disable @next/next/no-img-element -- 우리 API가 준 사진이라 Next 이미지 서버를 거치지 않는다 */
import { useState } from "react";
import type { UploadedImage } from "@/lib/api";
import s from "./trade.module.css";

/** 글의 사진. 휴대폰은 옆으로 넘겨 보고, 넓은 화면은 큰 사진 아래에서 골라 본다. 누르면 원래 크기로 연다. */
export function Gallery({ title, images }: { title: string; images: UploadedImage[] }) {
  const [at, setAt] = useState(0), big = images[at];
  const photo = (it: UploadedImage, i: number) => <a href={it.url} target="_blank" rel="noopener noreferrer"><img src={it.url} alt={`${title} 사진 ${i + 1}`} /></a>;
  return (
    <div className={s.gallery} data-count={images.length}>
      <ul className={s.strip} aria-label="사진">{images.map((it, i) => <li key={it.id}>{photo(it, i)}</li>)}</ul>
      <div className={s.stage}>
        {photo(big, at)}
        {images.length > 1 ? <div role="group" aria-label="사진 고르기">{images.map((it, i) => <button key={it.id} type="button" aria-pressed={i === at} aria-label={`사진 ${i + 1} 보기`} onClick={() => setAt(i)}><img src={it.url} alt="" /></button>)}</div> : null}
      </div>
    </div>
  );
}
