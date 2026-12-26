"use client";

import { useState } from "react";
import { Sheet } from "@/components/community/Sheet";
import { Icon } from "@/components/Icon";
import { pinChatMessage, reportChatMessage, type ChatMessage } from "@/lib/api";
import { previewOf } from "@/lib/chat";
import { attempt, REASONS } from "@/lib/community";
import { toast, toastError } from "@/lib/toast";
import s from "./chat.module.css";

/** 메시지를 신고하는 까닭 고르기 */
export function ReportSheet({ message, onClose }: { message: ChatMessage; onClose: () => void }) {
  const [busy, setBusy] = useState(false);
  async function report(reason: (typeof REASONS)[number]["value"]) {
    setBusy(true);
    if (await attempt(() => reportChatMessage(message, reason))) { onClose(); toast("신고했어요. 확인할게요."); }
    else setBusy(false);
  }
  return (
    <Sheet title="왜 신고해요?" desc="누가 신고했는지는 다른 학생에게 알리지 않아요." onClose={onClose}>
      {REASONS.map((it) => <button key={it.value} type="button" disabled={busy} onClick={() => void report(it.value)}>{it.label}</button>)}
    </Sheet>
  );
}

/** 메시지 하나로 할 일: 답장, 공지로 고정, 글 복사, 신고. 내 것이나 세종캠퍼스의 것이면 신고가 없고, 더 보낼 수 없는 방이면 답장이 없다. 닫은 방이면 고정도 없다 */
export function MessageMenu({ message, mine, closed, pinned, onReply, onClose }: { message: ChatMessage; mine: boolean; closed: boolean; pinned: boolean; onReply?: () => void; onClose: () => void }) {
  const [reporting, setReporting] = useState(false), [busy, setBusy] = useState(false);
  async function pin() {
    setBusy(true);
    if (await attempt(() => pinChatMessage(message))) { onClose(); toast("공지로 고정했어요"); }
    else setBusy(false);
  }
  const copy = () => navigator.clipboard.writeText(message.text).then(() => { onClose(); toast("글을 복사했어요"); }, () => toastError("글을 복사하지 못했어요. 다시 시도해 주세요."));
  if (reporting) return <ReportSheet message={message} onClose={onClose} />;
  return (
    <Sheet title="이 메시지를 어떻게 할까요?" onClose={onClose}>
      <p className={s.quote}>{previewOf(message)}</p>
      {onReply ? <button type="button" onClick={() => { onClose(); onReply(); }}><span className={s.act}><Icon name="reply" />답장하기</span></button> : null}
      {pinned || closed ? null : <button type="button" disabled={busy} onClick={() => void pin()}><span className={s.act}><Icon name="tack" />공지로 고정하기</span></button>}
      {message.text ? <button type="button" onClick={() => void copy()}><span className={s.act}><Icon name="paper" />글 복사하기</span></button> : null}
      {mine || message.official ? null : <button type="button" onClick={() => setReporting(true)}><span className={s.act}><Icon name="alert" />신고하기</span></button>}
    </Sheet>
  );
}
