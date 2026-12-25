"use client";

import { useRef, useState } from "react";
import { Icon } from "@/components/Icon";
import { ApiError, uploadAttachment, uploadedUrl, type Attachment, type FilePurpose } from "@/lib/api";
import { ACCEPT, isImage, MAX_FILES, prepare, sizeLabel } from "@/lib/attachments";
import { toastError } from "@/lib/toast";
import s from "./community.module.css";

const PHOTOS = ".jpg,.jpeg,.png,.webp";

/** 사진과 파일 고르기. photos를 주면 사진만 받는다. 고르면 바로 올리고, 글을 올릴 때 id로 붙인다. 붙이지 않은 파일은 서버가 하루 뒤에 지운다. */
export function AttachmentField({ purpose, photos = false, accept = photos ? PHOTOS : ACCEPT, files, onChange, onBusy }: { purpose?: FilePurpose; photos?: boolean; accept?: string; files: Attachment[]; onChange: (files: Attachment[]) => void; onBusy: (busy: boolean) => void }) {
  const input = useRef<HTMLInputElement>(null), [busy, setBusy] = useState(false);
  const mark = (on: boolean) => { setBusy(on); onBusy(on); };
  async function add(e: React.ChangeEvent<HTMLInputElement>) {
    const picked = [...(e.target.files ?? [])];
    e.target.value = ""; // 같은 파일을 다시 골라도 알 수 있게 비운다
    if (files.length + picked.length > MAX_FILES) { toastError(photos ? `사진은 ${MAX_FILES}장까지 넣을 수 있어요.` : `파일은 ${MAX_FILES}개까지 붙일 수 있어요.`); return; }
    mark(true);
    let done = files;
    try {
      for (const file of picked) {
        done = [...done, await uploadAttachment(await prepare(file), purpose)];
        onChange(done);
      }
    } catch (err) {
      toastError(err instanceof ApiError || err instanceof Error ? err.message : "파일을 올리지 못했어요. 잠시 뒤 다시 시도해 주세요.");
    }
    mark(false);
  }
  return (
    <section className={s.attach}>
      <div>
        <button type="button" disabled={busy || files.length >= MAX_FILES} onClick={() => input.current?.click()}><Icon name={photos ? "photo" : "clip"} size={22} />{busy ? "올리고 있어요" : photos ? "사진 넣기" : "사진, 파일 넣기"}</button>
        <small>{files.length}/{MAX_FILES}{photos ? "장" : "개"} · 하나에 10MB까지</small>
      </div>
      <input ref={input} type="file" hidden multiple accept={accept} onChange={add} />
      {files.length ? (
        <ul>
          {files.map((f) => (
            <li key={f.id}>
              {/* 로그인 쿠키로 받는 사진이라 next/image를 쓸 수 없다 */}
              {/* eslint-disable-next-line @next/next/no-img-element */}
              {isImage(f) ? <img src={uploadedUrl(f.id)} alt="" width={48} height={48} /> : <Icon name="clip" />}
              <span>{f.originalName}<small>{sizeLabel(f.sizeBytes)}</small></span>
              <button type="button" className={s.iconButton} aria-label={`${f.originalName} 빼기`} disabled={busy} onClick={() => onChange(files.filter((x) => x.id !== f.id))}><Icon name="no" size={20} /></button>
            </li>
          ))}
        </ul>
      ) : null}
    </section>
  );
}
