"use client";

import { useRef, useState } from "react";
import { Button } from "@/components/Button";
import { uploadClubImage, type UploadedImage } from "@/lib/api";
import { attempt } from "@/lib/community";
import { toastError } from "@/lib/toast";
import s from "./clubs.module.css";

const TYPES = ["image/jpeg", "image/png", "image/webp"], LIMIT = 5 * 1024 * 1024;

/** 사진 하나를 고르는 대로 올린다. 붙이는 것은 글을 저장할 때 한다 */
export function ImagePicker({ label, purpose, image, onChange }: { label: string; purpose: "CLUB_LOGO" | "CLUB_POST_IMAGE"; image: UploadedImage | null; onChange: (image: UploadedImage | null) => void }) {
  const picker = useRef<HTMLInputElement>(null), [uploading, setUploading] = useState(false);
  async function pick(file: File) {
    if (!TYPES.includes(file.type) || file.size > LIMIT) return toastError("JPG, PNG, WebP 이미지를 5MB까지 올릴 수 있어요.");
    setUploading(true);
    await attempt(async () => onChange(await uploadClubImage(purpose, file)));
    setUploading(false);
  }
  return (
    <>
      {/* eslint-disable-next-line @next/next/no-img-element -- 우리 API가 준 사진이라 Next 이미지 서버를 거치지 않는다 */}
      {image ? <img src={image.url} alt={`고른 ${label}`} className={s.poster} style={{ maxHeight: 200 }} /> : null}
      <div className={s.acts}>
        <Button disabled={uploading} onClick={() => picker.current?.click()}>{uploading ? "올리고 있어요" : `${label} ${image ? "바꾸기" : "넣기"}`}</Button>
        {image ? <Button onClick={() => onChange(null)}>{label} 빼기</Button> : null}
      </div>
      <input ref={picker} type="file" accept={TYPES.join()} hidden aria-label={`${label} 고르기`} onChange={(e) => { const file = e.target.files?.[0]; e.target.value = ""; if (file) void pick(file); }} />
    </>
  );
}
