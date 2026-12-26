"use client";

import { useRef, useState } from "react";
import { Icon } from "@/components/Icon";
import { prepare } from "@/lib/attachments";
import { attempt } from "@/lib/community";
import { MAX_POSTERS } from "@/lib/studentNews";
import { toastError } from "@/lib/toast";
import { Poster } from "./Poster";
import s from "./studentNews.module.css";

const TYPES = ["image/jpeg", "image/png", "image/webp"];
export type PickedPoster = { id: string; url: string };

/** 포스터를 고르는 대로 올린다. 첫 장이 목록에 보인다. upload는 올린 그림의 번호와 볼 주소를 준다 */
export function PosterPicker({ posters, upload, onChange }: { posters: PickedPoster[]; upload: (file: File) => Promise<PickedPoster>; onChange: (posters: PickedPoster[]) => void }) {
  const picker = useRef<HTMLInputElement>(null), [uploading, setUploading] = useState(false);
  async function pick(files: File[]) {
    if (files.some((it) => !TYPES.includes(it.type))) return toastError("JPG, PNG, WebP 이미지를 올릴 수 있어요.");
    if (posters.length + files.length > MAX_POSTERS) toastError(`포스터는 ${MAX_POSTERS}장까지 올릴 수 있어요. 앞의 것만 넣었어요.`);
    setUploading(true);
    let next = posters;
    for (const file of files.slice(0, MAX_POSTERS - posters.length)) {
      if (!await attempt(async () => { next = [...next, await upload(await prepare(file))]; })) break;
      onChange(next);
    }
    setUploading(false);
  }
  return (
    <>
      <ul className={s.ups}>
        {posters.map((it, i) => (
          <li key={it.id}>
            <Poster src={it.url} alt={`${i + 1}번째 포스터`} />
            {i ? null : <small>첫 장</small>}
            <button type="button" className={s.remove} aria-label={`${i + 1}번째 포스터 빼기`} disabled={uploading} onClick={() => onChange(posters.filter((x) => x !== it))}><Icon name="no" size={26} /></button>
          </li>
        ))}
        {posters.length < MAX_POSTERS ? <li><button type="button" className={s.add} disabled={uploading} onClick={() => picker.current?.click()}><Icon name="plus" />{uploading ? "올리고 있어요" : posters.length ? `${posters.length}/${MAX_POSTERS}` : "포스터 고르기"}</button></li> : null}
      </ul>
      <input ref={picker} type="file" accept={TYPES.join()} multiple hidden aria-label="포스터 고르기" onChange={(e) => { const files = [...(e.target.files ?? [])]; e.target.value = ""; if (files.length) void pick(files); }} />
    </>
  );
}
