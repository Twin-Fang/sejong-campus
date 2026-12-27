"use client";

import { useRef, useState } from "react";
import { Button } from "@/components/Button";
import { Icon } from "@/components/Icon";
import type { EmoticonItem, UploadedImage } from "@/lib/api";
import { attempt } from "@/lib/community";
import { IMAGE_TYPES, MAX_EMOTICONS, NAME_LENGTH, problemOf } from "@/lib/emoticon";
import { toastError } from "@/lib/toast";
import { Cover } from "./Cover";
import s from "./emoticon.module.css";

/** 고르는 중인 그림. 이미 있는 그림이면 id가, 새로 올린 그림이면 fileId가 있다 */
export type DraftItem = EmoticonItem & { url: string };
export const toItems = (drafts: DraftItem[]): EmoticonItem[] => drafts.map(({ id, fileId, name }) => ({ id, fileId, name: name.trim() }));

/** 묶음에 넣을 그림들. 고르는 대로 올리고, 이름을 적고 순서를 바꾼다 */
export function ItemsField({ items, setItems, upload, onUploading }: { items: DraftItem[]; setItems: (change: (now: DraftItem[]) => DraftItem[]) => void; upload: (file: File) => Promise<UploadedImage>; onUploading: (uploading: boolean) => void }) {
  const picker = useRef<HTMLInputElement>(null), [progress, setProgress] = useState("");
  async function pick(files: File[]) {
    if (items.length + files.length > MAX_EMOTICONS) return toastError(`그림은 ${MAX_EMOTICONS}개까지 넣을 수 있어요.`);
    onUploading(true);
    for (const [i, file] of files.entries()) {
      setProgress(files.length > 1 ? `${files.length}개 가운데 ${i + 1}개째 올리고 있어요` : "올리고 있어요");
      const problem = await problemOf(file);
      if (problem) { toastError(`${file.name}: ${problem}`); continue; }
      if (!await attempt(async () => { const { id, url } = await upload(file); setItems((now) => [...now, { id: null, fileId: id, name: "", url }]); })) break;
    }
    setProgress("");
    onUploading(false);
  }
  const move = (from: number, to: number) => setItems((now) => { const next = [...now]; next.splice(to, 0, ...next.splice(from, 1)); return next; });
  return (
    <>
      {items.length ? (
        <ol className={s.items}>
          {items.map((it, i) => (
            <li key={it.id ?? it.fileId}>
              <Cover url={it.url}>{i ? null : <b>대표 그림</b>}</Cover>
              <input aria-label={`${i + 1}번째 그림 이름`} placeholder="예: 안녕" maxLength={NAME_LENGTH} value={it.name} onChange={(e) => { const name = e.target.value; setItems((now) => now.map((old, at) => (at === i ? { ...old, name } : old))); }} />
              <div className={s.moves}>
                <button type="button" aria-label={`${i + 1}번째 그림 앞으로 옮기기`} disabled={!i} onClick={() => move(i, i - 1)}><Icon name="left" size={20} /></button>
                <button type="button" aria-label={`${i + 1}번째 그림 빼기`} onClick={() => setItems((now) => now.filter((_, at) => at !== i))}><Icon name="no" size={20} /></button>
                <button type="button" aria-label={`${i + 1}번째 그림 뒤로 옮기기`} disabled={i === items.length - 1} onClick={() => move(i, i + 1)}><Icon name="next" size={20} /></button>
              </div>
            </li>
          ))}
        </ol>
      ) : null}
      <Button className={s.add} disabled={!!progress || items.length >= MAX_EMOTICONS} onClick={() => picker.current?.click()}>{progress || "그림 넣기"}</Button>
      <input ref={picker} type="file" accept={IMAGE_TYPES.join()} multiple hidden aria-label="이모티콘 그림 고르기" onChange={(e) => { const files = [...(e.target.files ?? [])]; e.target.value = ""; if (files.length) void pick(files); }} />
    </>
  );
}
