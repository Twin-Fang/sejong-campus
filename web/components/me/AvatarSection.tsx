"use client";

import { useState } from "react";
import { Avatar } from "@/components/Avatar";
import { ApiError, AVATARS, saveAvatar, type AvatarCode } from "@/lib/api";
import { useMe, useSetMe } from "@/lib/me";
import { toast, toastError } from "@/lib/toast";
import s from "./introduction.module.css";

/** 프로필 캐릭터를 고른다. 누르면 저장하기를 누르지 않아도 바로 바뀐다. */
export function AvatarSection() {
  const me = useMe(), setMe = useSetMe();
  const [busy, setBusy] = useState(false);

  async function pick(code: AvatarCode) {
    if (busy || code === me.avatar) return;
    setBusy(true);
    try {
      setMe(await saveAvatar(code));
      toast("캐릭터를 바꿨어요");
    } catch (err) {
      toastError(err instanceof ApiError ? err.message : "지금은 캐릭터를 바꾸지 못했어요. 잠시 뒤 다시 시도해 주세요.");
    } finally {
      setBusy(false);
    }
  }
  return (
    <fieldset className={s.avatars}>
      <legend>프로필 캐릭터</legend>
      <p>{me.photoUrl ? "사진을 지우면 고른 캐릭터가 보여요." : "누르면 바로 바뀌어요."}</p>
      <div>
        {AVATARS.map((code) => (
          <button key={code} type="button" aria-pressed={me.avatar === code} onClick={() => void pick(code)}><Avatar code={code} photo={null} size={72} /></button>
        ))}
      </div>
    </fieldset>
  );
}
