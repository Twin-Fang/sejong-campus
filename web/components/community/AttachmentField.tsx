"use client";

import { useRef, useState } from "react";
import { Icon, type IconName } from "@/components/Icon";
import { ApiError, uploadAttachment, uploadedUrl, type Attachment, type FilePurpose } from "@/lib/api";
import { ACCEPT, extensionOf, isImage, MAX_FILES, prepare, sizeLabel } from "@/lib/attachments";
import { toastError } from "@/lib/toast";
import s from "./attachment.module.css";

const PHOTO = /^\.(jpe?g|png|gif|webp)$/;
// 문의는 사진만 받고 GIF는 받지 않는다. 서버의 INQUIRY_IMAGE와 같다
const PHOTOS = ".jpg,.jpeg,.png,.webp";
type Picks = { purpose?: FilePurpose; photos?: boolean; accept?: string };
type Files = { files: Attachment[]; onChange: (files: Attachment[]) => void };

/** 사진 버튼과 파일 버튼. photos를 주면 사진만 받는다. 고르면 바로 올리고, 글을 올릴 때 id로 붙인다. 붙이지 않은 파일은 서버가 하루 뒤에 지운다. */
export function AttachButtons({ purpose, photos = false, accept = photos ? PHOTOS : ACCEPT, files, onChange, busy, onBusy }: Files & Picks & { busy: boolean; onBusy: (busy: boolean) => void }) {
  const types = accept.split(",");
  async function add(picked: File[]) {
    if (files.length + picked.length > MAX_FILES) { toastError(photos ? `사진은 ${MAX_FILES}장까지 넣을 수 있어요.` : `파일은 ${MAX_FILES}개까지 붙일 수 있어요.`); return; }
    onBusy(true);
    let done = files;
    try {
      for (const file of picked) {
        done = [...done, await uploadAttachment(await prepare(file), purpose)];
        onChange(done);
      }
    } catch (err) {
      toastError(err instanceof ApiError || err instanceof Error ? err.message : "파일을 올리지 못했어요. 잠시 뒤 다시 시도해 주세요.");
    }
    onBusy(false);
  }
  const shared = { disabled: busy || files.length >= MAX_FILES, onPick: add };
  return (
    <div className={s.buttons}>
      <PickButton icon="photo" label="사진" accept={types.filter((it) => PHOTO.test(it)).join(",")} {...shared} />
      {photos ? null : <PickButton icon="clip" label="파일" accept={types.filter((it) => !PHOTO.test(it)).join(",")} {...shared} />}
      <small role="status">{busy ? "올리고 있어요" : files.length ? `${files.length}/${MAX_FILES}` : ""}</small>
    </div>
  );
}

function PickButton({ icon, label, accept, disabled, onPick }: { icon: IconName; label: string; accept: string; disabled: boolean; onPick: (files: File[]) => void }) {
  const input = useRef<HTMLInputElement>(null);
  return (
    <>
      <button type="button" aria-label={`${label} 넣기`} disabled={disabled} onClick={() => input.current?.click()}><Icon name={icon} size={22} />{label}</button>
      <input ref={input} type="file" hidden multiple accept={accept} onChange={(e) => {
        const picked = [...(e.target.files ?? [])];
        e.target.value = ""; // 같은 파일을 다시 골라도 알 수 있게 비운다
        if (picked.length) onPick(picked);
      }} />
    </>
  );
}

/** 넣은 사진은 타일로, 파일은 카드로 보여 준다. */
export function AttachmentList({ files, onChange, busy }: Files & { busy: boolean }) {
  const images = files.filter(isImage), documents = files.filter((f) => !isImage(f));
  const removeButton = (f: Attachment, size: number) => <button type="button" aria-label={`${f.originalName} 빼기`} disabled={busy} onClick={() => onChange(files.filter((x) => x.id !== f.id))}><i><Icon name="no" size={size} /></i></button>;
  return (
    <>
      {/* 로그인 쿠키로 받는 사진이라 next/image를 쓸 수 없다 */}
      {/* eslint-disable-next-line @next/next/no-img-element */}
      {images.length ? <ul className={s.photos} aria-label="넣은 사진">{images.map((f) => <li key={f.id}><img src={uploadedUrl(f.id)} alt={f.originalName} width={104} height={104} />{removeButton(f, 14)}</li>)}</ul> : null}
      {documents.length ? (
        <ul className={s.documents} aria-label="넣은 파일">
          {documents.map((f) => <li key={f.id}><b data-type={extensionOf(f.originalName)} aria-hidden="true">{extensionOf(f.originalName)}</b><span><strong>{f.originalName}</strong><small>{sizeLabel(f.sizeBytes)}</small></span>{removeButton(f, 20)}</li>)}
        </ul>
      ) : null}
    </>
  );
}

/** 입력 칸 사이에 놓는 사진과 파일 넣기. */
export function AttachmentField({ onBusy, ...rest }: Files & Picks & { onBusy: (busy: boolean) => void }) {
  const [busy, setBusy] = useState(false);
  return (
    <section className={s.field} aria-label="사진과 파일">
      <AttachButtons {...rest} busy={busy} onBusy={(on) => { setBusy(on); onBusy(on); }} />
      <AttachmentList files={rest.files} onChange={rest.onChange} busy={busy} />
    </section>
  );
}
