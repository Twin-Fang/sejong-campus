"use client";

import { useState } from "react";
import { Icon } from "@/components/Icon";
import { photoUrl, type FeedPhoto } from "@/lib/api";
import s from "./feed.module.css";

/** 볼 수 있는 학생만 받는 사진. 지웠거나 볼 수 없게 됐으면 그림으로 자리를 채운다 */
export function Photo({ photo, alt, lazy = true, onReady }: { photo: FeedPhoto; alt: string; lazy?: boolean; onReady?: () => void }) {
  const [failed, setFailed] = useState(false);
  if (failed) return <span className={s.noPhoto} role="img" aria-label="지금은 볼 수 없는 사진"><Icon name="photo" size={40} /></span>;
  // eslint-disable-next-line @next/next/no-img-element -- 로그인 쿠키로 받는 사진이라 next/image를 쓸 수 없다
  return <img className={s.photo} src={photoUrl(photo)} alt={alt} loading={lazy ? "lazy" : undefined} draggable={false} onLoad={onReady} onError={() => { setFailed(true); onReady?.(); }} />;
}
