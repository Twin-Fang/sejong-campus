import { Button } from "@mantine/core";
import { useCallback, useEffect, useRef, useState, type KeyboardEvent } from "react";
import { getAdminChatMessages } from "@/lib/api";
import { refreshPending } from "../AdminNav";
import { Waiting } from "../clubs/[id]/parts";
import { useAct } from "../clubs/useAct";
import { useLoad } from "../useLoad";
import { Bubbles } from "./Bubbles";
import s from "./conversation.module.css";
import { Log } from "./Log";

const REFRESH_MS = 5000;

type Api = { send: (id: string, body: { clientMessageId: string; content: string }) => Promise<unknown>; read: (id: string, seq: number) => Promise<unknown> };

/** 보고 있는 동안 5초마다 새로 받는다 */
export function useRefresh(reload: () => Promise<unknown>) {
  useEffect(() => {
    const timer = setInterval(() => { if (document.visibilityState === "visible") void reload(); }, REFRESH_MS);
    return () => clearInterval(timer);
  }, [reload]);
}

/** 세종캠퍼스 이름으로 말하는 방의 대화. 보고 있는 동안 새 메시지를 이어 받고 읽은 것으로 한다. 아직 보낸 적이 없어 방이 없으면 chatRoomId가 null이다 */
export function Conversation({ id, chatRoomId, closed, named = false, api, onChange }: { id: string; chatRoomId: string | null; closed?: boolean; /** 여러 학생이 있어 누가 한 말인지 적는다 */ named?: boolean; api: Api; /** 보냈거나 새 메시지를 읽었다 */ onChange?: () => Promise<unknown> }) {
  const { data: latest, error, reload } = useLoad(useCallback(async () => (chatRoomId ? getAdminChatMessages(chatRoomId, Number.MAX_SAFE_INTEGER) : { messages: [], hasMore: false }), [chatRoomId]));
  const [text, setText] = useState(""), { busy, act } = useAct(), box = useRef<HTMLDivElement>(null), sending = useRef<{ content: string; id: string } | null>(null);
  useRefresh(reload);
  const last = latest?.messages.at(-1)?.seq ?? 0;
  useEffect(() => {
    if (!last) return;
    api.read(id, last).then(() => { refreshPending(); void onChange?.(); }, () => {});
  }, [api, id, last, onChange]);
  if (!latest) return <Waiting error={error} />;
  async function send() {
    const content = text.trim();
    if (!content || busy) return;
    // 보내졌는지 모른 채 다시 보내도 한 번만 남게 한다
    if (sending.current?.content !== content) sending.current = { content, id: crypto.randomUUID() };
    const { id: clientMessageId } = sending.current;
    if (!await act(() => api.send(id, { clientMessageId, content }))) return;
    sending.current = null;
    setText("");
    await Promise.all([reload(), onChange?.()]);
    if (box.current) box.current.scrollTop = 0; // 거꾸로 쌓아서 0이 맨 아래다
  }
  function onKeyDown(e: KeyboardEvent) {
    // 한글을 조합하는 중의 Enter와, 자판에 줄바꿈이 따로 없는 휴대폰의 Enter로는 보내지 않는다
    if (e.key !== "Enter" || e.shiftKey || e.nativeEvent.isComposing || matchMedia("(hover: none)").matches) return;
    e.preventDefault();
    void send();
  }
  return (
    <div className={s.talk}>
      <div ref={box} className={s.log} tabIndex={0} role="log" aria-label="대화"><div><Log roomId={chatRoomId ?? ""} latest={latest}>{(messages) => <Bubbles messages={messages} named={named} />}</Log></div></div>
      {closed ? <p className={s.closed}>닫은 채팅방이에요. 지난 대화는 볼 수 있어요.</p> : (
        <form className={s.write} onSubmit={(e) => { e.preventDefault(); void send(); }}>
          <div className={s.box}><textarea aria-label="메시지" placeholder="세종캠퍼스 이름으로 보내기" rows={1} maxLength={1000} value={text} onChange={(e) => setText(e.target.value)} onKeyDown={onKeyDown} /><Button type="submit" radius="xl" loading={busy} disabled={!text.trim()}>보내기</Button></div>
          <p className={s.hint}>Enter로 보내고 Shift+Enter로 줄을 바꿔요</p>
        </form>
      )}
    </div>
  );
}
