"use client";

import { useState } from "react";
import { Icon } from "@/components/Icon";
import s from "./studentNews.module.css";

/** 볼 수 있는 사람만 받는 포스터. 그새 내려가 받지 못하면 그림으로 자리를 채운다 */
export function Poster({ src, alt, lazy = true }: { src: string; alt: string; lazy?: boolean }) {
  const [failed, setFailed] = useState(false);
  if (failed) return <span className={s.poster} role="img" aria-label="지금은 볼 수 없는 포스터"><Icon name="photo" size={32} /></span>;
  // eslint-disable-next-line @next/next/no-img-element -- 로그인 쿠키로 받는 그림이라 next/image를 쓸 수 없다
  return <img className={s.poster} src={src} alt={alt} width={300} height={420} loading={lazy ? "lazy" : undefined} draggable={false} onError={() => setFailed(true)} />;
}
