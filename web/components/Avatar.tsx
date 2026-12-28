"use client";

import { useState } from "react";
import { profilePhotoSrc, type AvatarCode } from "@/lib/api";
import s from "./avatar.module.css";

/** 프로필 사진. 올린 사진이 없거나 받지 못하면 캐릭터다. 캐릭터는 원으로 자르면 N, E, 정문이 잘려서 둥근 사각형으로 보인다. */
export function Avatar({ code, photo, size }: { code: AvatarCode; photo: string | null; size: number }) {
  const [failed, setFailed] = useState<string | null>(null);
  // eslint-disable-next-line @next/next/no-img-element -- 로그인 쿠키로 받는 사진이라 next/image를 거치지 않는다
  if (photo && photo !== failed) return <img className={s.avatar} data-photo="" src={profilePhotoSrc(photo)} width={size} height={size} alt="프로필 사진" onError={() => setFailed(photo)} />;
  // eslint-disable-next-line @next/next/no-img-element -- 화면 크기에 맞춰 줄여 둔 정적 그림이다
  return <img className={s.avatar} src={`/avatars/${code}.webp`} width={size} height={size} alt={`${code === "GATE" ? "정문" : code} 캐릭터`} />;
}
