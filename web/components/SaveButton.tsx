"use client";

import { useRouter } from "next/navigation";
import { useState } from "react";
import { ApiError, deleteSave, putSave } from "@/lib/api";
import { useMaybeMe } from "@/lib/me";
import { toast, toastError } from "@/lib/toast";
import { Icon, playHit } from "./Icon";
import s from "./ui.module.css";

const changeNotice = (id: string, saved: boolean) => (saved ? putSave(id) : deleteSave(id));

/** 책갈피 버튼. 공지가 아닌 것은 change로 저장하는 법을 준다. 누르면 바로 바뀌고, 요청이 실패하면 되돌리고 까닭을 알린다. */
export function SaveButton({ documentId, initial, change = changeNotice }: { documentId: string; initial: boolean; change?: (id: string, saved: boolean) => Promise<unknown> }) {
  const [saved, setSaved] = useState(initial);
  const router = useRouter(), me = useMaybeMe();
  async function toggle(e: React.MouseEvent<HTMLButtonElement>) {
    playHit(e.currentTarget);
    // 저장은 개인 것이라, 로그인 전이면 로그인부터 한다
    if (!me) { router.push("/login"); return; }
    const next = !saved;
    setSaved(next);
    try {
      await change(documentId, next);
      toast(next ? "저장했어요" : "저장을 풀었어요", next ? "done" : "undone");
    } catch (err) {
      setSaved(!next);
      toastError(err instanceof ApiError ? err.message : "지금은 저장하지 못했어요. 잠시 뒤 다시 시도해 주세요.");
    }
  }
  return (
    <button type="button" className={`${s.save} hit`} aria-pressed={saved} aria-label={saved ? "저장했어요. 누르면 저장을 풀어요" : "저장하기"} onClick={toggle}>
      <Icon name="bookmark" />
    </button>
  );
}
