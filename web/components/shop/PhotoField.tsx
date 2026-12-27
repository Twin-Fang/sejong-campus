"use client";

/* eslint-disable @next/next/no-img-element -- 우리 API가 준 사진이라 Next 이미지 서버를 거치지 않는다 */
import { useRef, useState } from "react";
import { Icon } from "@/components/Icon";
import m from "@/components/market/market.module.css";
import { prepare } from "@/lib/attachments";
import { attempt } from "@/lib/community";
import { toastError } from "@/lib/toast";
import s from "./shop.module.css";

const TYPES = ["image/jpeg", "image/png", "image/webp"];
export type Photo = { id: string; url: string };

/** 사진을 고르는 대로 올린다. onChange는 지금 값을 받아 바꾸는 함수를 받아, 올리는 동안 적은 다른 것을 덮어쓰지 않는다 */
export function PhotoField({ label, photos, max, upload, onChange }: { label: string; photos: Photo[]; max: number; upload: (file: File) => Promise<Photo>; onChange: (change: (now: Photo[]) => Photo[]) => void }) {
  const picker = useRef<HTMLInputElement>(null), [busy, setBusy] = useState(false);
  async function pick(files: File[]) {
    if (files.some((it) => !TYPES.includes(it.type))) return toastError("JPG, PNG, WebP 이미지를 올릴 수 있어요.");
    const room = max - photos.length;
    if (files.length > room) toastError(`사진은 ${max}장까지 올릴 수 있어요. 앞의 것만 넣었어요.`);
    setBusy(true);
    for (const file of files.slice(0, room)) {
      if (!await attempt(async () => { const added = await upload(await prepare(file)); onChange((now) => [...now, added]); })) break;
    }
    setBusy(false);
  }
  return (
    <fieldset className={s.photos}>
      <legend>{label}</legend>
      <ul className={m.uploads}>
        {photos.map((it, i) => <li key={it.id}><img src={it.url} alt={`${i + 1}번째 사진`} /><button type="button" aria-label={`${i + 1}번째 사진 빼기`} disabled={busy} onClick={() => onChange((now) => now.filter((x) => x.id !== it.id))}><Icon name="no" size={18} /></button></li>)}
        {photos.length < max ? <li><button type="button" className={m.add} disabled={busy} onClick={() => picker.current?.click()}>{busy ? "올리고 있어요" : max > 1 ? `사진 고르기 ${photos.length}/${max}` : "사진 고르기"}</button></li> : null}
      </ul>
      <input ref={picker} type="file" accept={TYPES.join()} multiple={max > 1} hidden aria-label={label} onChange={(e) => { const files = [...(e.target.files ?? [])]; e.target.value = ""; if (files.length) void pick(files); }} />
    </fieldset>
  );
}
