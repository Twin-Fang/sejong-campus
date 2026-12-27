"use client";

import { useCallback, useEffect, useMemo, useRef, useState, useSyncExternalStore } from "react";
import { ApiError, getChatMessages, getChatRoom, readChat, sendChatMessage, setChatViewing, uploadAttachment, type ChatMessage, type ChatReactionType, type ChatRead, type ChatReply, type ChatRoomDetail, type Emoticon } from "./api";
import { prepare } from "./attachments";
import { listenChat, refreshRooms, refreshUnread, setViewing } from "./chat";
import { attempt, reasonOf } from "./community";
import { useKept } from "./kept";
import { toastError } from "./toast";
import { useReactions } from "./useReactions";

/** 보내는 중이거나 보내지 못한 메시지. fileIds와 documentIds는 이미 올린 것이라 다시 보낼 때 또 올리지 않는다 */
export type Outgoing = { clientMessageId: string; content: string; photos: { file: File; url: string }[]; fileIds: string[]; documents: File[]; documentIds: string[]; reply: ChatReply | null; emoticon: Emoticon | null; failed: boolean };
export type ChatRoomState = ReturnType<typeof useChatRoom>;

const VIEWING_MS = 20_000, FILL_DELAY_MS = 300, MAX_PAGE = 100, OLDER_PAGE = 50;
/** 받는 순서가 바뀔 수 있어 번호로 줄을 세우고, 두 번 온 것은 하나만 둔다 */
const merge = (now: ChatMessage[], next: ChatMessage[]) => [...new Map([...now, ...next].map((it) => [it.id, it])).values()].sort((a, b) => a.seq - b.seq);
/** 읽은 위치는 뒤로 가지 않는다. 방을 받는 동안 실시간으로 온 읽음을 잃지 않게 큰 번호만 남긴다 */
const keepReads = (now: ChatRoomDetail | null, next: ChatRoomDetail): ChatRoomDetail => {
  const reads = new Map(now?.participants.map((it) => [it.id, it.lastReadSeq]));
  return { ...next, participants: next.participants.map((it) => ({ ...it, lastReadSeq: Math.max(it.lastReadSeq, reads.get(it.id) ?? 0) })) };
};
const applyRead = (now: ChatRoomDetail | null, { participantId, seq }: ChatRead) =>
  now && { ...now, participants: now.participants.map((it) => (it.id === participantId ? { ...it, lastReadSeq: Math.max(it.lastReadSeq, seq) } : it)) };

function useVisible() {
  return useSyncExternalStore((watcher) => {
    document.addEventListener("visibilitychange", watcher);
    return () => document.removeEventListener("visibilitychange", watcher);
  }, () => document.visibilityState === "visible", () => true);
}

/** 채팅방 하나. 처음에 최근 메시지를 받고, 그 뒤는 실시간으로 받으며 빠진 것은 번호로 이어 받는다. 방이 바뀌면 key로 새로 그린다 */
export function useChatRoom(roomId: string) {
  const [detail, setDetail] = useState<ChatRoomDetail | null>(null), [error, setError] = useState<unknown>(null);
  const [messages, setMessages] = useState<ChatMessage[]>([]), [hasOlder, setHasOlder] = useState(false), [outgoing, setOutgoing] = useKept<Outgoing[]>("outgoing", []);
  // 보내다 로그인이 풀려 남은 메시지는 다시 보내기를 누르게 한다
  useEffect(() => { setOutgoing((now) => now.map((it) => ({ ...it, failed: true }))); }, [setOutgoing]);
  const visible = useVisible(), { show, mark, received, hidden, heard, react } = useReactions();
  // filled까지는 빠진 번호가 없는지 이미 확인했다. 처음 받기 전에는 null이다
  const filled = useRef<number | null>(null), highest = useRef(0), filling = useRef<ReturnType<typeof setTimeout>>(undefined);
  // 화면에 있는 메시지의 가장 작은 번호. 다시 연결되면 여기부터 다시 받아 끊긴 동안 숨기거나 다시 보인 것도 맞춘다
  const lowest = useRef(0), recheck = useRef(false);
  const loadingOlder = useRef(false), sending = useRef(Promise.resolve());

  const reloadRoom = useCallback(() => getChatRoom(roomId).then((room) => setDetail((now) => keepReads(now, room)), setError), [roomId]);
  /** 최근 메시지부터 새로 채운다. 차단한 뒤에는 그 참여자의 id를 주어 이미 받은 말도 뺀다 */
  const reload = useCallback((blockedId?: string) => {
    const since = mark();
    return Promise.all([getChatRoom(roomId), getChatMessages(roomId)]).then(([room, page]) => {
      const last = page.messages.at(-1)?.seq ?? 0;
      setDetail((now) => keepReads(now, room));
      setMessages((now) => merge(page.messages, now.filter((it) => it.seq > last && it.senderId !== blockedId)));
      received(page.messages, since);
      setHasOlder(page.hasMore);
      filled.current = Math.max(filled.current ?? 0, last);
    });
  }, [roomId, mark, received]);
  /** 빠진 번호를 한 번 이어 받는다. 차단한 사람의 번호는 받아도 비어 있으므로 그 뒤로는 다시 묻지 않는다 */
  const fillSoon = useCallback(() => {
    filling.current ??= setTimeout(async () => {
      filling.current = undefined;
      if (filled.current === null) return;
      const until = highest.current, afterSeq = recheck.current && lowest.current ? lowest.current - 1 : filled.current;
      recheck.current = false;
      const since = mark();
      try {
        const page = await getChatMessages(roomId, { afterSeq, size: MAX_PAGE });
        if (page.hasMore) await reload(); // 오래 끊겨 많이 쌓였으면 최근 것부터 다시 보인다
        else {
          setMessages((now) => merge(now, page.messages));
          received(page.messages, since);
        }
        filled.current = Math.max(filled.current, until, page.messages.at(-1)?.seq ?? 0);
      } catch (err) {
        // 연결이 끊긴 것이면 다시 연결될 때 또 받는다
        if (err instanceof ApiError && err.status === 404) setError(err);
      }
    }, FILL_DELAY_MS);
  }, [roomId, reload, mark, received]);
  const receive = useCallback((message: ChatMessage) => {
    highest.current = Math.max(highest.current, message.seq);
    if (message.type === "HIDDEN") hidden(message.id);
    // 아직 받지 않은 이전 메시지를 숨긴 것이면 넘긴다. 끼워 넣으면 그 사이를 받지 못한다
    setMessages((now) => (now.length && message.seq < now[0].seq ? now : merge(now, [message])));
    if (message.clientMessageId) setOutgoing((now) => now.filter((it) => it.clientMessageId !== message.clientMessageId));
    if (filled.current === null) return;
    if (message.seq === filled.current + 1) filled.current = message.seq;
    else if (message.seq > filled.current) fillSoon();
  }, [fillSoon, setOutgoing, hidden]);

  useEffect(() => {
    const stop = listenChat({
      message: (message) => {
        if (message.roomId !== roomId) return;
        receive(message);
        // NOTICE는 공지를 고정하거나 내렸을 때도 온다
        if (message.type === "JOINED" || message.type === "LEFT" || message.type === "NOTICE") void reloadRoom();
      },
      read: (read) => { if (read.roomId === roomId) setDetail((now) => applyRead(now, read)); },
      react: (change) => { if (change.roomId === roomId) heard(change); },
      connect: () => { recheck.current = true; fillSoon(); void reloadRoom(); },
    });
    // 받는 동안 온 것이 있으면 이어 받는다
    reload().then(() => { if (highest.current > (filled.current ?? 0)) fillSoon(); }, setError);
    return () => { stop(); clearTimeout(filling.current); filling.current = undefined; };
  }, [roomId, receive, reload, reloadRoom, fillSoon, heard]);

  const ready = detail !== null, last = messages.at(-1)?.seq, first = messages[0]?.seq ?? 0;
  useEffect(() => { lowest.current = first; }, [first]);
  // 보고 있는 방은 푸시를 받지 않는다. 알리지 못해도 푸시가 한 번 더 올 뿐이라 화면에는 띄우지 않는다
  useEffect(() => {
    if (!visible || !ready) return;
    const tell = () => setChatViewing(roomId, true).catch(() => {});
    // 보고 있다고 알리기 전의 읽음은 오지 않으므로, 알린 뒤에 다시 받아 맞춘다
    void tell().then(reloadRoom);
    const timer = setInterval(tell, VIEWING_MS);
    setViewing(roomId);
    return () => { clearInterval(timer); setViewing(null); setChatViewing(roomId, false).catch(() => {}); };
  }, [roomId, visible, ready, reloadRoom]);
  // 읽었다고 알리지 못하면 다음 메시지나 다음에 열 때 다시 알린다
  useEffect(() => { if (visible && last) readChat(roomId, last).then(() => { void refreshRooms(); void refreshUnread(); }, () => {}); }, [roomId, visible, last]);

  /** seq까지의 이전 메시지를 이어 받는다. 받지 못하면 false다. 이미 받는 중이면 그대로 둔다 */
  async function loadUntil(seq: number, size = MAX_PAGE) {
    if (loadingOlder.current || !hasOlder) return true;
    loadingOlder.current = true;
    const since = mark();
    const done = await attempt(async () => {
      let from = messages[0].seq, more = true, found: ChatMessage[] = [];
      while (more && from > seq) {
        const page = await getChatMessages(roomId, { beforeSeq: from, size });
        found = [...page.messages, ...found];
        more = page.hasMore;
        from = page.messages[0]?.seq ?? 0;
      }
      setMessages((now) => merge(now, found));
      received(found, since);
      setHasOlder(more);
    });
    loadingOlder.current = false;
    return done;
  }
  const loadOlder = () => loadUntil(messages[0].seq - 1, OLDER_PAGE);
  const update = (id: string, next: Partial<Outgoing>) => setOutgoing((now) => now.map((it) => (it.clientMessageId === id ? { ...it, ...next } : it)));
  async function deliver({ clientMessageId, content, photos, fileIds, documents, documentIds, reply, emoticon }: Outgoing) {
    let uploaded = fileIds, sentDocuments = documentIds;
    try {
      for (const { file } of photos.slice(uploaded.length)) uploaded = [...uploaded, (await uploadAttachment(await prepare(file), "CHAT_IMAGE")).id];
      for (const file of documents.slice(sentDocuments.length)) sentDocuments = [...sentDocuments, (await uploadAttachment(file, "CHAT_FILE")).id];
      receive(await sendChatMessage(roomId, { clientMessageId, content, fileIds: uploaded, documentIds: sentDocuments, replyToId: reply?.id ?? null, emoticonId: emoticon?.id ?? null }));
      photos.forEach((it) => URL.revokeObjectURL(it.url));
    } catch (err) {
      update(clientMessageId, { failed: true, fileIds: uploaded, documentIds: sentDocuments });
      // 연결이 안 된 것은 말풍선 아래에 적는다. 서버가 거절한 것은 까닭도 알려 준다
      if (!(err instanceof ApiError) || err.status < 500) toastError(err instanceof Error ? err.message : reasonOf(err));
    }
  }
  /** 쓴 차례대로 하나씩 보낸다 */
  const queue = (message: Outgoing) => { sending.current = sending.current.then(() => deliver(message)); };
  function send(content: string, files: File[] = [], documents: File[] = [], reply: ChatReply | null = null, emoticon: Emoticon | null = null) {
    const message: Outgoing = { clientMessageId: crypto.randomUUID(), content, photos: files.map((file) => ({ file, url: URL.createObjectURL(file) })), fileIds: [], documents, documentIds: [], reply, emoticon, failed: false };
    setOutgoing((now) => [...now, message]);
    queue(message);
  }
  function resend(message: Outgoing) {
    update(message.clientMessageId, { failed: false });
    queue(message);
  }
  function discard(message: Outgoing) {
    message.photos.forEach((it) => URL.revokeObjectURL(it.url));
    setOutgoing((now) => now.filter((it) => it.clientMessageId !== message.clientMessageId));
  }
  /** 거절당하면 닫혔거나 상대가 나간 방일 수 있어 방을 다시 받는다 */
  const reactTo = async (message: ChatMessage, type: ChatReactionType | null) => { if (!await attempt(() => react(message, type))) void reloadRoom(); };
  const shown = useMemo(() => messages.map(show), [messages, show]);
  return { detail, error, messages: shown, react: reactTo, hasOlder, outgoing, loadOlder, loadUntil, send, resend, discard, reload, reloadRoom };
}
