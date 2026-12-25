"use client";

import { useRouter } from "next/navigation";
import { useRef, useState } from "react";
import { ApiError, deleteSave, putSave } from "@/lib/api";
import { useMaybeMe } from "@/lib/me";
import { toast, toastError } from "@/lib/toast";
import { Icon, playHit } from "./Icon";
import s from "./ui.module.css";

const changeNotice = (id: string, saved: boolean) => (saved ? putSave(id) : deleteSave(id));

/** 책갈피 버튼. 공지가 아닌 것은 change로 저장하는 법을 주고, change가 글을 돌려주면 저장했을 때 그 글로 알린다. 누르면 바로 바뀌고, 저장하지 못하면 마지막으로 저장한 상태로 되돌리고 까닭을 알린다. */
export function SaveButton({ documentId, initial, change = changeNotice }: { documentId: string; initial: boolean; change?: (id: string, saved: boolean) => Promise<string | void> }) {
  const [saved, setSaved] = useState(initial);
  const stored = useRef(initial), latest = useRef(initial);
  const queue = useRef(Promise.resolve());
  const router = useRouter(), me = useMaybeMe();
  function toggle(e: React.MouseEvent<HTMLButtonElement>) {
    playHit(e.currentTarget);
    // 저장은 개인 것이라, 로그인 전이면 로그인부터 한다
    if (!me) { router.push("/login"); return; }
    latest.current = !latest.current;
    setSaved(latest.current);
    // 이어서 눌러도 앞의 요청이 끝난 뒤에 보내 서버에 닿는 순서가 바뀌지 않게 한다. 그사이 여러 번 눌렀으면 마지막 상태만 보낸다
    queue.current = queue.current.then(async () => {
      const next = latest.current;
      if (next === stored.current) return;
      try {
        const message = await change(documentId, next);
        stored.current = next;
        toast(next ? message || "저장했어요" : "저장을 풀었어요", next ? "done" : "undone");
      } catch (err) {
        latest.current = stored.current;
        setSaved(stored.current);
        toastError(err instanceof ApiError ? err.message : "지금은 저장하지 못했어요. 잠시 뒤 다시 시도해 주세요.");
      }
    });
  }
  return (
    <button type="button" className={`${s.save} hit`} aria-pressed={saved} aria-label={saved ? "저장했어요. 누르면 저장을 풀어요" : "저장하기"} onClick={toggle}>
      <Icon name="bookmark" />
    </button>
  );
}
