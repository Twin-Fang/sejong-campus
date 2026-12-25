"use client";

import { useSyncExternalStore } from "react";
import { CHAT_SOCKET_URL, getChatRooms, type ChatDomain, type ChatMessage, type ChatRoom, type ChatRoomKind } from "./api";
import { reasonOf } from "./community";
import { dayLabel, clock, isToday } from "./when";

/** 방이 딸린 서비스의 채팅 목록 주소. 방은 그 아래에 있다. 친구, 과목, 팀은 목록이 생길 때까지 장터의 방 화면에서 연다 */
export const CHAT_HOMES: Record<ChatRoomKind, string> = { MARKET_DIRECT: "/market/chat", MARKET_GROUP: "/market/chat", CLUB_GROUP: "/clubs/chat", FRIEND_DIRECT: "/market/chat", COURSE_GROUP: "/market/chat", TEAM_GROUP: "/market/chat" };

// 머리줄, 아래 메뉴, 채팅 목록이 같은 방 목록을 본다. viewing은 지금 보고 있는 방이다
type State = { rooms: ChatRoom[] | null; error: string; viewing: string | null };
let state: State = { rooms: null, error: "", viewing: null };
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
// 지금 들어와 있는 서비스. 목록과 새 메시지 점은 이 서비스의 방만 본다
let domain: ChatDomain = "MARKET";
/** 안 읽은 수와 마지막 메시지는 서버가 센다. 늦게 온 이전 응답은 버린다 */
export async function refreshRooms(): Promise<void> {
  const mine = ++latest;
  try {
    const { content } = await getChatRooms(domain);
    if (mine === latest) change({ rooms: content, error: "" });
  } catch (err) {
    if (mine === latest) change({ error: reasonOf(err) });
  }
}

const REFRESH_DELAY_MS = 300;
let refreshing: ReturnType<typeof setTimeout> | undefined;
/** 메시지가 한꺼번에 와도 목록은 한 번만 다시 받는다 */
function refreshSoon() {
  refreshing ??= setTimeout(() => { refreshing = undefined; void refreshRooms(); }, REFRESH_DELAY_MS);
}

/** 실시간으로 온 메시지와, 연결되거나 다시 연결된 때를 듣는다 */
type Listener = { message: (message: ChatMessage) => void; connect: () => void };
const listeners = new Set<Listener>();
export const listenChat = (listener: Listener) => { listeners.add(listener); return () => void listeners.delete(listener); };

const HEARTBEAT_MS = 10_000, MAX_RETRY_MS = 30_000;
/** 실시간 연결. 모든 방의 메시지가 회원마다 하나인 채널로 온다. 돌려주는 함수를 부르면 끊는다 */
export function connectChat(memberId: string, service: ChatDomain): () => void {
  domain = service;
  let stop = () => {}, stopped = false;
  void refreshRooms();
  void import("@stomp/stompjs").then(({ Client, ReconnectionTimeMode, TickerStrategy }) => {
    if (stopped) return;
    const client = new Client({
      brokerURL: CHAT_SOCKET_URL, connectionTimeout: 10_000, discardWebsocketOnCommFailure: true,
      // 가려진 탭에서는 브라우저가 타이머를 늦춰 신호가 끊기므로 워커에서 보낸다
      heartbeatIncoming: HEARTBEAT_MS, heartbeatOutgoing: HEARTBEAT_MS, heartbeatStrategy: TickerStrategy.Worker,
      // 서버가 다시 켜질 때 모두 한꺼번에 몰리지 않게 처음 간격을 흩고, 실패할 때마다 두 배로 늘린다
      reconnectDelay: 1000 + Math.random() * 2000, maxReconnectDelay: MAX_RETRY_MS, reconnectTimeMode: ReconnectionTimeMode.EXPONENTIAL,
      onConnect: () => {
        client.subscribe(`/topic/sejong-campus.chat.${memberId}`, (frame) => {
          const message = JSON.parse(frame.body) as ChatMessage;
          listeners.forEach((it) => it.message(message));
          refreshSoon();
        });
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

/** 목록의 때: "09:30", "어제", "12월 23일" */
export const roomTime = (iso: string) => (isToday(iso) ? clock(iso) : dayLabel(iso));
/** 목록의 마지막 말 */
export const previewOf = (message: ChatMessage) => message.content || "사진을 보냈어요";
