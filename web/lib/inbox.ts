"use client";

import { useEffect, useSyncExternalStore } from "react";
import { countInbox, getInbox, readInbox, readInboxItem, type InboxItem } from "./api";
import { attempt, reasonOf } from "./community";

export const INBOX = "/notifications";

// 머리줄의 종, 작은 창, 알림 화면이 같은 알림함을 본다. items가 null이면 아직 받지 않은 것이다
type State = { items: InboxItem[] | null; error: string; unread: number };
const EMPTY: State = { items: null, error: "", unread: 0 };
let state = EMPTY;
let reading: Promise<unknown> = Promise.resolve();
const listeners = new Set<() => void>();
const subscribe = (listener: () => void) => { listeners.add(listener); return () => void listeners.delete(listener); };
function change(next: Partial<State>): void {
  state = { ...state, ...next };
  listeners.forEach((listener) => listener());
}
export const useInbox = () => useSyncExternalStore(subscribe, () => state, () => EMPTY);

/** 로그아웃하면 다음 학생에게 보이지 않게 비운다 */
export const clearInbox = () => change(EMPTY);

/** 읽었다고 보내는 중이면 끝난 뒤에 센다. 점은 없어도 쓰는 데 지장이 없어 실패하면 그대로 둔다 */
export const countUnreadInbox = () => reading.then(countInbox).then(({ count }) => change({ unread: count })).catch(() => {});

export function loadInbox(): void {
  change({ error: "" });
  reading.then(getInbox).then(({ content }) => change({ items: content }), (err) => change({ error: reasonOf(err) }));
}

/** 화면을 다시 볼 때마다 부른다. refresh는 렌더할 때마다 바뀌지 않는 함수여야 한다 */
export function useOnReturn(refresh: () => void): void {
  useEffect(() => {
    const onVisible = () => { if (document.visibilityState === "visible") refresh(); };
    document.addEventListener("visibilitychange", onVisible);
    return () => document.removeEventListener("visibilitychange", onVisible);
  }, [refresh]);
}

/** 알림을 눌러 화면으로 갈 때. 화면을 보는 데 지장이 없어 실패해도 알리지 않는다 */
export function markRead(id: string): void {
  change({ items: state.items?.map((it) => (it.id === id ? { ...it, read: true } : it)) ?? null });
  reading = readInboxItem(id).catch(() => {});
  void countUnreadInbox();
}

export async function markAllRead(): Promise<void> {
  if (await attempt(readInbox)) change({ items: state.items?.map((it) => ({ ...it, read: true })) ?? null, unread: 0 });
}
