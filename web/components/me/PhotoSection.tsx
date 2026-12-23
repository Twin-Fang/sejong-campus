"use client";

import { useRef, useState, type ChangeEvent } from "react";
import { Button } from "@/components/Button";
import { ProfilePhoto } from "@/components/ProfilePhoto";
import { ApiError, deletePhoto, savePhoto, type Me } from "@/lib/api";
import { useMe, useSetMe } from "@/lib/me";
import { toast } from "@/lib/toast";
import s from "./introduction.module.css";
import { PhotoCropDialog } from "./PhotoCropDialog";

const TYPES = ["image/png", "image/jpeg", "image/webp"];
const UNREADABLE = "사진을 열지 못했어요. PNG, JPG, WebP 사진을 골라 주세요.";

async function openImage(file: File): Promise<HTMLImageElement> {
  const image = new Image();
  const url = URL.createObjectURL(file);
  try {
    image.src = url;
    await image.decode();
    return image;
  } finally {
    URL.revokeObjectURL(url);
  }
}

/** 프로필 사진을 고르고, 자르고, 지운다. 고르면 저장하기를 누르지 않아도 바로 바뀐다. */
export function PhotoSection() {
  const me = useMe(), setMe = useSetMe();
  const input = useRef<HTMLInputElement>(null);
  const [image, setImage] = useState<HTMLImageElement | null>(null);
  const [busy, setBusy] = useState(false);

  async function pick(e: ChangeEvent<HTMLInputElement>) {
    const file = e.target.files?.[0];
    e.target.value = ""; // 같은 사진을 다시 골라도 change가 나게 한다
    if (!file) return;
    if (!TYPES.includes(file.type)) return toast(UNREADABLE);
    try { setImage(await openImage(file)); } catch { toast(UNREADABLE); }
  }
  async function change(action: () => Promise<Me>, done: string) {
    if (busy) return;
    setBusy(true);
    try {
      setMe(await action());
      setImage(null);
      toast(done);
    } catch (err) {
      toast(err instanceof ApiError ? err.message : "지금은 사진을 바꾸지 못했어요. 잠시 뒤 다시 시도해 주세요.");
    } finally {
      setBusy(false);
    }
  }
  return (
    <div className={s.photo}>
      <ProfilePhoto url={me.photoUrl} size={96} />
      <div>
        <p className={s.photoActs}>
          <Button disabled={busy} onClick={() => input.current?.click()}>{me.photoUrl ? "사진 바꾸기" : "사진 올리기"}</Button>
          {me.photoUrl ? <Button variant="link" disabled={busy} onClick={() => change(deletePhoto, "사진을 지웠어요")}>사진 지우기</Button> : null}
        </p>
        <small>PNG, JPG, WebP 사진을 쓸 수 있어요.</small>
        <input ref={input} type="file" accept={TYPES.join(",")} hidden aria-label="프로필 사진 파일" onChange={pick} />
      </div>
      {image ? <PhotoCropDialog image={image} busy={busy} onClose={() => setImage(null)} onDone={(photo) => change(() => savePhoto(photo), "사진을 바꿨어요")} /> : null}
    </div>
  );
}
