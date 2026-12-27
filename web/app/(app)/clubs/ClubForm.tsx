"use client";

import { useState, type FormEvent, type ReactNode } from "react";
import { useGoBack } from "@/components/BackLink";
import { Button } from "@/components/Button";
import c from "@/components/community/community.module.css";
import { Icon } from "@/components/Icon";
import m from "@/components/market/market.module.css";
import { useAskLeave } from "@/components/meet/useAskLeave";
import { attempt } from "@/lib/community";
import s from "./clubs.module.css";

type Props = { title: string; submit: string; /** 적거나 고친 것이 있는지. LeaveGuard를 넣은 폼은 거기서 물어서 비운다 */ dirty?: boolean; ready: boolean; /** 여러 화면으로 나뉜 폼의 앞 화면. 없으면 이 화면에서 나간다 */ onBack?: () => void; /** 저장하고 다음 화면으로 보낸다 */ onSubmit: () => Promise<unknown>; children: ReactNode };

/** 동아리에서 무언가를 쓰고 고치는 화면의 틀. 적은 것이 있으면 나가기 전에 묻는다 */
export function ClubForm({ title, submit, dirty = false, ready, onBack, onSubmit, children }: Props) {
  const [sending, setSending] = useState(false), goBack = useGoBack("/clubs/mine");
  const { ask, dialog } = useAskLeave(dirty && !sending, "저장하지 않고 나갈까요?", "적은 내용이 사라져요.");
  async function send(e: FormEvent) {
    e.preventDefault();
    if (!ready || sending) return;
    setSending(true);
    if (!await attempt(onSubmit)) setSending(false);
  }
  return (
    <form className={`${c.form} ${m.form} ${s.write}`} onSubmit={(e) => void send(e)}>
      <button type="button" className={`${c.back} hit`} onClick={onBack ?? (() => ask(goBack))}><Icon name="arrow" />뒤로</button>
      <h1>{title}</h1>
      {children}
      <div className={c.dock}><Button type="submit" variant="main" disabled={!ready || sending}>{sending ? "보내고 있어요" : submit}</Button></div>
      {dialog}
    </form>
  );
}
