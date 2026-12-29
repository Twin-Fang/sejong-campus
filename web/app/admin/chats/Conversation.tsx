import { Button, Textarea } from "@mantine/core";
import { useCallback, useEffect, useRef, useState } from "react";
import { getAdminChatMessages } from "@/lib/api";
import { refreshPending } from "../AdminNav";
import { Waiting } from "../clubs/[id]/parts";
import { useAct } from "../clubs/useAct";
import s from "../members/members.module.css";
import { useLoad } from "../useLoad";
import { Log } from "./Log";

const REFRESH_MS = 5000;

type Api = { send: (id: string, body: { clientMessageId: string; content: string }) => Promise<unknown>; read: (id: string, seq: number) => Promise<unknown> };

/** 세종캠퍼스 이름으로 말하는 방의 대화. 보고 있는 동안 새 메시지를 이어 받고 읽은 것으로 한다. 아직 보낸 적이 없어 방이 없으면 chatRoomId가 null이다 */
export function Conversation({ id, chatRoomId, closed, hint, api, onSent }: { id: string; chatRoomId: string | null; closed?: boolean; /** 받는 사람에게 어떻게 보이는지 */ hint: string; api: Api; onSent?: () => Promise<unknown> }) {
  const { data: latest, error, reload } = useLoad(useCallback(async () => (chatRoomId ? getAdminChatMessages(chatRoomId, Number.MAX_SAFE_INTEGER) : { messages: [], hasMore: false }), [chatRoomId]));
  const [text, setText] = useState(""), { busy, act } = useAct(), box = useRef<HTMLDivElement>(null), sending = useRef<{ content: string; id: string } | null>(null);
  useEffect(() => {
    const timer = setInterval(() => { if (document.visibilityState === "visible") void reload(); }, REFRESH_MS);
    return () => clearInterval(timer);
  }, [reload]);
  const last = latest?.messages.at(-1)?.seq ?? 0;
  useEffect(() => {
    if (!last) return;
    if (box.current) box.current.scrollTop = box.current.scrollHeight;
    api.read(id, last).then(refreshPending, () => {});
  }, [api, id, last]);
  if (!latest) return <Waiting error={error} />;
  async function send() {
    const content = text.trim();
    // 보내졌는지 모른 채 다시 보내도 한 번만 남게 한다
    if (sending.current?.content !== content) sending.current = { content, id: crypto.randomUUID() };
    const { id: clientMessageId } = sending.current;
    if (!await act(() => api.send(id, { clientMessageId, content }))) return;
    sending.current = null;
    setText("");
    await Promise.all([reload(), onSent?.()]);
  }
  return (
    <>
      <div ref={box} style={{ maxHeight: "50vh", overflowY: "auto" }} tabIndex={0} role="log" aria-label="대화"><Log roomId={chatRoomId ?? ""} latest={latest} /></div>
      {closed ? <p className={s.meta}>닫은 채팅방이에요. 지난 대화는 볼 수 있어요.</p> : (
        <form className={s.form} style={{ marginTop: 16 }} onSubmit={(e) => { e.preventDefault(); if (text.trim() && !busy) void send(); }}>
          <Textarea label="메시지" description={hint} maxLength={1000} autosize minRows={2} value={text} onChange={(e) => setText(e.target.value)} />
          <div><Button type="submit" loading={busy} disabled={!text.trim()}>보내기</Button></div>
        </form>
      )}
    </>
  );
}
