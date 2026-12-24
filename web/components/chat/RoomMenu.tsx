"use client";

import { useRouter } from "next/navigation";
import { useState } from "react";
import { Button } from "@/components/Button";
import c from "@/components/community/community.module.css";
import { Sheet } from "@/components/community/Sheet";
import { Dialog } from "@/components/Dialog";
import { Icon } from "@/components/Icon";
import { blockChatParticipant, leaveChat, reportChatMessage, setChatMuted, type ChatMessage, type ChatParticipant, type ChatRoomDetail } from "@/lib/api";
import { previewOf, refreshRooms } from "@/lib/chat";
import { attempt, REASONS } from "@/lib/community";
import { toast } from "@/lib/toast";
import type { ChatRoomState } from "@/lib/useChatRoom";
import { whenLabel } from "@/lib/when";
import s from "./chat.module.css";

const REPORTABLE = 20;
type Step = { name: "menu" | "messages" | "people" | "leave" } | { name: "reason"; message: ChatMessage } | { name: "block"; person: ChatParticipant };

/** 채팅방의 점 세 개: 알림, 신고, 차단, 나가기. 신고는 메시지 하나를 골라서 한다 */
export function RoomMenu({ chat, detail: { room, participants }, home, leaveDesc }: { chat: ChatRoomState; detail: ChatRoomDetail; home: string; leaveDesc: string }) {
  const router = useRouter(), [step, setStep] = useState<Step | null>(null), [busy, setBusy] = useState(false);
  const close = () => setStep(null), group = room.peer === null;
  const others = participants.filter((it) => it.id !== room.myParticipantId && !it.blocked);
  const said = chat.messages.filter((it) => it.type === "MESSAGE" && it.senderId && it.senderId !== room.myParticipantId).slice(-REPORTABLE).reverse();
  async function run(action: () => Promise<unknown>, done?: string) {
    setBusy(true);
    const ok = await attempt(action);
    setBusy(false);
    if (ok && done) { close(); toast(done); }
    return ok;
  }
  const mute = () => run(async () => { await setChatMuted(room.id, !room.muted); await chat.reloadRoom(); void refreshRooms(); });
  async function leave() {
    if (!await run(() => leaveChat(room.id), "채팅방에서 나갔어요")) return;
    void refreshRooms();
    router.replace(home);
  }
  return (
    <>
      <button type="button" className={c.iconButton} aria-label="채팅방 더 보기" onClick={() => setStep({ name: "menu" })}><Icon name="more" size={22} /></button>
      {step?.name === "menu" ? (
        <Sheet key="menu" title="무엇을 할까요?" onClose={close}>
          <button type="button" role="switch" aria-checked={!room.muted} disabled={busy} onClick={() => void mute()}>채팅 알림<i className={s.switch} aria-hidden="true" /></button>
          {said.length ? <button type="button" onClick={() => setStep({ name: "messages" })}>신고하기</button> : null}
          {others.length ? <button type="button" onClick={() => setStep(group ? { name: "people" } : { name: "block", person: others[0] })}>{group ? "차단하기" : "이 학생 차단하기"}</button> : null}
          <button type="button" onClick={() => setStep({ name: "leave" })}>채팅방 나가기</button>
        </Sheet>
      ) : null}
      {step?.name === "messages" ? (
        <Sheet key="messages" title="어떤 메시지를 신고할까요?" onClose={close}>
          <div className={s.choices}>{said.map((it) => <button key={it.id} type="button" onClick={() => setStep({ name: "reason", message: it })}><span><span className={s.clip}>{previewOf(it)}</span><small>{group ? `${it.sender} · ` : ""}{whenLabel(it.createdAt)}</small></span></button>)}</div>
        </Sheet>
      ) : null}
      {step?.name === "reason" ? (
        <Sheet key="reason" title="왜 신고해요?" desc="누가 신고했는지는 다른 학생에게 알리지 않아요." onClose={close}>
          {REASONS.map((it) => <button key={it.value} type="button" disabled={busy} onClick={() => void run(() => reportChatMessage(step.message, it.value), "신고했어요. 확인할게요.")}>{it.label}</button>)}
        </Sheet>
      ) : null}
      {step?.name === "people" ? (
        <Sheet key="people" title="누구를 차단할까요?" onClose={close}>
          <div className={s.choices}>{others.map((it) => <button key={it.id} type="button" onClick={() => setStep({ name: "block", person: it })}>{it.name}</button>)}</div>
        </Sheet>
      ) : null}
      {step?.name === "block" ? (
        <Sheet key="block" title="이 학생을 차단할까요?" desc={`${step.person.name} 님의 메시지와 글, 댓글이 보이지 않아요. 내 정보에서 언제든 풀 수 있어요.`} onClose={close}
          action={<Button variant="danger" disabled={busy} onClick={() => void run(async () => { await blockChatParticipant(room.id, step.person.id); await chat.reload(step.person.id); void refreshRooms(); }, "차단했어요")}>차단하기</Button>} />
      ) : null}
      <Dialog open={step?.name === "leave"} onClose={close} title="채팅방에서 나갈까요?"
        actions={<><Button onClick={close}>닫기</Button><Button variant="danger" disabled={busy} onClick={() => void leave()}>나가기</Button></>}>
        {leaveDesc}
      </Dialog>
    </>
  );
}
