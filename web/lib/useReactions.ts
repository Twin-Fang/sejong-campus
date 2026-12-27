import { useCallback, useRef, useState } from "react";
import { putChatReaction, REACTIONS, type ChatMessage, type ChatReactionChange, type ChatReactionType } from "./api";

type Reacted = Pick<ChatMessage, "reactions" | "myReaction">;
/** 내 공감을 type으로 바꾼 것. null이면 취소한 것이다 */
const withMine = ({ reactions, myReaction }: Reacted, type: ChatReactionType | null): Reacted => {
  const counts = new Map(reactions.map((it) => [it.type, it.count]));
  if (myReaction) counts.set(myReaction, (counts.get(myReaction) ?? 1) - 1);
  if (type) counts.set(type, (counts.get(type) ?? 0) + 1);
  return { reactions: REACTIONS.flatMap(({ type }) => { const count = counts.get(type) ?? 0; return count > 0 ? [{ type, count }] : []; }), myReaction: type };
};

/** 메시지를 받은 뒤에 바뀐 공감. 받은 메시지에 show로 덧씌워 보인다 */
export function useReactions() {
  // order는 몇 번째로 바뀐 것인지다. 그 뒤에 요청해서 받은 메시지에는 이미 담겨 있으므로 지운다
  const changed = useRef(new Map<string, Reacted & { order: number }>()), order = useRef(0), versions = useRef(new Map<string, number>());
  // 아직 서버에 다 보내지 못한 내 공감. 먼저 화면에 보인다
  const sending = useRef(new Map<string, ChatReactionType | null>());
  const [shown, setShown] = useState<{ changed: Map<string, Reacted>; mine: Map<string, ChatReactionType | null> }>({ changed: new Map(), mine: new Map() });
  const refresh = useCallback(() => setShown({ changed: new Map(changed.current), mine: new Map(sending.current) }), []);
  const change = useCallback((id: string, { reactions, myReaction }: Reacted) => { changed.current.set(id, { reactions, myReaction, order: ++order.current }); refresh(); }, [refresh]);

  const show = useCallback((message: ChatMessage): ChatMessage => {
    // 배포하는 동안 이전 서버가 준 메시지에는 공감 칸이 없다
    const now = { ...message, reactions: message.reactions ?? [], ...shown.changed.get(message.id) }, mine = shown.mine.get(message.id);
    return mine === undefined ? now : { ...now, ...withMine(now, mine) };
  }, [shown]);
  /** 메시지를 요청하기 직전의 자리. 받은 뒤 received에 준다 */
  const mark = useCallback(() => order.current, []);
  const received = useCallback((messages: ChatMessage[], since: number) => {
    for (const { id } of messages) if ((changed.current.get(id)?.order ?? Infinity) <= since) changed.current.delete(id);
    refresh();
  }, [refresh]);
  /** 숨긴 메시지가 다시 보일 때는 그때의 공감이 메시지에 담겨 온다 */
  const hidden = useCallback((id: string) => { changed.current.delete(id); refresh(); }, [refresh]);
  /** 실시간은 순서가 바뀌어 올 수 있어 version이 큰 것만 따른다 */
  const heard = useCallback(({ messageId, version, ...next }: ChatReactionChange) => {
    if (version <= (versions.current.get(messageId) ?? 0)) return;
    versions.current.set(messageId, version);
    change(messageId, next);
  }, [change]);
  /** 공감하거나 취소한다(null). 바로 보이고, 실패하면 되돌리고 던진다. 이어서 바꾸면 앞의 것이 끝난 뒤 마지막 것만 보낸다 */
  const react = useCallback(async (message: ChatMessage, type: ChatReactionType | null) => {
    const { id } = message, busy = sending.current.has(id);
    sending.current.set(id, type);
    refresh();
    if (busy) return;
    try {
      let sent: ChatReactionType | null;
      do {
        sent = sending.current.get(id) ?? null;
        await putChatReaction(message, sent);
        change(id, withMine(changed.current.get(id) ?? message, sent));
      } while (sending.current.get(id) !== sent);
    } finally {
      sending.current.delete(id);
      refresh();
    }
  }, [change, refresh]);
  return { show, mark, received, hidden, heard, react };
}
