"use client";

import { useRef, useState } from "react";
import { Button } from "@/components/Button";
import { Icon } from "@/components/Icon";
import { uploadAttachment, uploadedUrl, type FilePurpose } from "@/lib/api";
import { prepare } from "@/lib/attachments";
import { attempt } from "@/lib/community";
import { toastError } from "@/lib/toast";
import s from "./clubs.module.css";

const TYPES = ["image/jpeg", "image/png", "image/webp"];

/** 나와 운영진만 받을 수 있는 사진 한 장을 고르는 대로 올린다. 붙이는 것은 신청할 때 한다 */
export function PhotoPick({ label, action = `${label} 올리기`, purpose, fileId, onChange }: { label: string; /** 고르기 전 버튼의 글 */ action?: string; purpose: FilePurpose; fileId: string | null; onChange: (fileId: string | null) => void }) {
  const picker = useRef<HTMLInputElement>(null), [uploading, setUploading] = useState(false), choose = () => picker.current?.click();
  async function pick(file: File) {
    if (!TYPES.includes(file.type)) return toastError("JPG, PNG, WebP 사진을 올릴 수 있어요.");
    setUploading(true);
    await attempt(async () => onChange((await uploadAttachment(await prepare(file), purpose)).id));
    setUploading(false);
  }
  return (
    <>
      {fileId ? (
        <div className={s.picked}>
          {/* eslint-disable-next-line @next/next/no-img-element -- 로그인 쿠키로 받는 사진이라 Next 이미지 서버를 거치지 않는다 */}
          <img src={uploadedUrl(fileId)} alt={`내가 올린 ${label}`} className={s.thumb} />
          <Button disabled={uploading} aria-label={`${label} 다시 고르기`} onClick={choose}>{uploading ? "올리고 있어요" : "다시 고르기"}</Button>
          <Button disabled={uploading} aria-label={`${label} 빼기`} onClick={() => onChange(null)}>빼기</Button>
        </div>
      ) : <button type="button" className={s.drop} disabled={uploading} onClick={choose}><Icon name="photo" size={22} />{uploading ? "올리고 있어요" : action}</button>}
      <input ref={picker} type="file" accept={TYPES.join()} hidden aria-label={`${label} 고르기`} onChange={(e) => { const file = e.target.files?.[0]; e.target.value = ""; if (file) void pick(file); }} />
    </>
  );
}
