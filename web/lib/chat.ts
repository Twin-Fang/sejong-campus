"use client";

import { useSyncExternalStore } from "react";
import { CHAT_SOCKET_URL, countUnreadChat, getChatRooms, type ChatDomain, type ChatMessage, type ChatReactionChange, type ChatRead, type ChatReply, type ChatRoom, type ChatRoomKind } from "./api";
import { reasonOf } from "./community";
import { nameOf } from "./market";
import { dayLabel, isToday } from "./when";

/** 모든 채팅의 목록. 친구, 과목, 팀 채팅방은 그 아래에 있다 */
export const CHAT = "/chat";
/** 방이 딸린 서비스의 채팅 목록 주소. 방은 그 아래에 있다 */
export const CHAT_HOMES: Record<ChatRoomKind, string> = { MARKET_DIRECT: "/market/chat", MARKET_GROUP: "/market/chat", CLUB_GROUP: "/clubs/chat", CLUB_LEADER_GROUP: "/clubs/chat", FRIEND_DIRECT: CHAT, COURSE_GROUP: CHAT, TEAM_GROUP: CHAT, GATHER_GROUP: CHAT, SUPPORT_GROUP: CHAT };
/** 이름을 모두 공개하는 방인지. 같이 하기의 방은 이름을 가려서 학번과 학과까지 보여야 누구인지 구별된다 */
export const isNamed = (kind: ChatRoomKind) => CHAT_HOMES[kind] === CHAT && kind !== "GATHER_GROUP";
export const roomHref = ({ kind, id }: Pick<ChatRoom, "kind" | "id">) => `${CHAT_HOMES[kind]}/${id}`;
// 서버가 탈퇴한 학생에게 붙이는 이름. 학번과 학과가 없어 줄이면 "학생"만 남는다
const WITHDRAWN = "탈퇴한 학생";
/** "24학번 컴퓨터공학과 한세종"에서 이름만 */
export const onlyName = (name: string) => (name === WITHDRAWN ? name : nameOf(name));
/** 이름을 모두 공개하는 채팅방에서는 "24학번 컴퓨터공학과 한세종"을 이름만으로 줄여 보인다 */
export const shortName = (kind: ChatRoomKind, name: string) => (isNamed(kind) ? onlyName(name) : name);

// 머리줄, 아래 메뉴, 채팅 목록이 같은 방 목록을 본다. viewing은 지금 보고 있는 방이다
type State = { rooms: ChatRoom[] | null; error: string; viewing: string | null; /** 모든 서비스의 안 읽은 메시지 수. 본체 머리줄의 점에 쓴다 */ unread: number };
let state: State = { rooms: null, error: "", viewing: null, unread: 0 };
const watchers = new Set<() => void>();
function change(next: Partial<State>) {
  state = { ...state, ...next };
  watchers.forEach((watcher) => watcher());
}
const watch = (watcher: () => void) => { watchers.add(watcher); return () => void watchers.delete(watcher); };
export const useChatRooms = () => useSyncExternalStore(watch, () => state, () => state);
/** 메뉴의 점. 보고 있는 방과 알림을 끈 방은 뺀다 */
export const useNewChat = () => useChatRooms().rooms?.some((it) => it.unreadCount > 0 && !it.muted && it.id !== state.viewing) ?? false;
export const setViewing = (viewing: string | null) => change({ viewing });

let latest = 0;
/** 목록에 담을 방. ALL은 모든 서비스다 */
export type ChatScope = ChatDomain | "ALL";
// 지금 들어와 있는 서비스. 목록과 새 메시지 점은 이 서비스의 방만 본다
let scope: ChatScope = "MARKET";
/** 안 읽은 수와 마지막 메시지는 서버가 센다. 늦게 온 이전 응답은 버린다 */
export async function refreshRooms(): Promise<void> {
  const mine = ++latest;
  try {
    const { content } = await getChatRooms(scope === "ALL" ? undefined : scope);
    if (mine === latest) change({ rooms: content, error: "" });
  } catch (err) {
    if (mine === latest) change({ error: reasonOf(err) });
  }
}

/** 점은 없어도 쓰는 데 지장이 없어 실패하면 그대로 둔다 */
export const refreshUnread = () => countUnreadChat().then(({ count }) => change({ unread: count }), () => {});
export const clearUnread = () => change({ unread: 0 });

const REFRESH_DELAY_MS = 300;
let refreshing: ReturnType<typeof setTimeout> | undefined;
/** 메시지가 한꺼번에 와도 목록은 한 번만 다시 받는다 */
function refreshSoon() {
  refreshing ??= setTimeout(() => { refreshing = undefined; void refreshRooms(); }, REFRESH_DELAY_MS);
}

/** 실시간으로 온 메시지와, 연결되거나 다시 연결된 때를 듣는다 */
type Listener = { message: (message: ChatMessage) => void; /** 보고 있는 방에서 누가 읽었다 */ read: (read: ChatRead) => void; /** 보고 있는 방에서 누가 공감했다 */ react: (change: ChatReactionChange) => void; connect: () => void };
const listeners = new Set<Listener>();
export const listenChat = (listener: Listener) => { listeners.add(listener); return () => void listeners.delete(listener); };

const HEARTBEAT_MS = 10_000, MAX_RETRY_MS = 30_000, REFUSE_MS = 5_000;
/** 실시간 연결. 모든 방의 메시지가 회원마다 하나인 채널로 온다. 돌려주는 함수를 부르면 끊는다 */
export function connectChat(memberId: string, service: ChatScope): () => void {
  scope = service;
  let stop = () => {}, stopped = false, refused = false, connectedAt = 0;
  void refreshRooms();
  void import("@stomp/stompjs").then(({ Client, ReconnectionTimeMode, TickerStrategy }) => {
    if (stopped) return;
    const client = new Client({
      brokerURL: CHAT_SOCKET_URL, connectionTimeout: 10_000, discardWebsocketOnCommFailure: true,
      // 가려진 탭에서는 브라우저가 타이머를 늦춰 신호가 끊기므로 워커에서 보낸다
      heartbeatIncoming: HEARTBEAT_MS, heartbeatOutgoing: HEARTBEAT_MS, heartbeatStrategy: TickerStrategy.Worker,
      // 서버가 다시 켜질 때 모두 한꺼번에 몰리지 않게 처음 간격을 흩고, 실패할 때마다 두 배로 늘린다
      reconnectDelay: 1000 + Math.random() * 2000, maxReconnectDelay: MAX_RETRY_MS, reconnectTimeMode: ReconnectionTimeMode.EXPONENTIAL,
      // 배포하는 동안 이전 서버에 닿으면 모르는 공감 채널을 거절하며 연결을 끊는다. 다음 연결에서는 공감을 빼고 메시지와 읽음을 받고, 그다음에 다시 물어본다
      onStompError: () => { refused = Date.now() - connectedAt < REFUSE_MS; },
      onConnect: () => {
        connectedAt = Date.now();
        client.subscribe(`/topic/sejong-campus.chat.${memberId}`, (frame) => {
          const message = JSON.parse(frame.body) as ChatMessage;
          listeners.forEach((it) => it.message(message));
          refreshSoon();
        });
        client.subscribe(`/topic/sejong-campus.chat-read.${memberId}`, (frame) => {
          const read = JSON.parse(frame.body) as ChatRead;
          listeners.forEach((it) => it.read(read));
        });
        if (!refused) client.subscribe(`/topic/sejong-campus.chat-reaction.${memberId}`, (frame) => {
          const change = JSON.parse(frame.body) as ChatReactionChange;
          listeners.forEach((it) => it.react(change));
        });
        refused = false;
        listeners.forEach((it) => it.connect());
        void refreshRooms();
      },
    });
    client.activate();
    stop = () => void client.deactivate();
  });
  return () => {
    stopped = true;
    stop();
    latest++;
    change({ rooms: null, error: "" });
  };
}

const TIME = new Intl.DateTimeFormat("ko-KR", { timeZone: "Asia/Seoul", hour: "numeric", minute: "2-digit", hour12: true }), DAY = new Intl.DateTimeFormat("ko-KR", { timeZone: "Asia/Seoul", dateStyle: "full" });
/** 말풍선 옆의 때: "오후 12:30" */
export const chatTime = (iso: string) => TIME.format(new Date(iso));
/** 날짜가 바뀐 자리: "2026년 12월 28일 월요일" */
export const chatDay = (iso: string) => DAY.format(new Date(iso));
/** 목록의 때: "오전 9:30", "어제", "12월 23일" */
export const roomTime = (iso: string) => (isToday(iso) ? chatTime(iso) : dayLabel(iso));
/** 들어오고 나간 것과 공지를 고정한 것을 알리는 말. "24학번 컴퓨터공학과 한세종 님이 들어왔어요"를 이름만으로 줄인다 */
export const noteOf = (kind: ChatRoomKind, { content }: ChatMessage) => (isNamed(kind) ? content.replace(/^\d{2}학번 .*(?<= )(?=\S+ 님이 )/, "") : content);
/** 이 메시지에 답장할 때 위에 보일 말. 서버가 주는 것과 같다 */
export const replyOf = ({ id, seq, senderId, sender, text, files, documents, emoticon, content }: ChatMessage): ChatReply => ({ id, seq, senderId, sender: sender ?? "", content: text || (emoticon ? content : files.length ? "사진" : documents[0]?.originalName ?? "") });
/** 목록의 마지막 말 */
export const previewOf = (message: ChatMessage) => message.content || "사진을 보냈어요";
