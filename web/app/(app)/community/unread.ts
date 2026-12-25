import { useSyncExternalStore } from "react";
import { setTabDot } from "@/components/service";
import { getUnreadCount, readAllNotifications, readNotification } from "@/lib/api";
import { attempt } from "@/lib/community";
import { countUnreadInbox } from "@/lib/inbox";
import { ACTIVITY } from "./service";

// 읽지 않은 커뮤니티 알림의 수. 메뉴의 점과 내 활동의 탭이 같은 수를 쓴다
let unread = 0;
let reading: Promise<unknown> = Promise.resolve();
const listeners = new Set<() => void>();
const subscribe = (listener: () => void) => { listeners.add(listener); return () => { listeners.delete(listener); }; };
const getUnread = () => unread;

function setUnread(count: number): void {
  unread = count;
  setTabDot(ACTIVITY, count > 0);
  listeners.forEach((listener) => listener());
}
export const useUnread = () => useSyncExternalStore(subscribe, getUnread, getUnread);

/** 읽었다고 보내는 중이면 끝난 뒤에 센다. 점은 없어도 쓰는 데 지장이 없어 실패하면 그대로 둔다 */
export const countUnread = () => reading.then(getUnreadCount).then(({ count }) => setUnread(count)).catch(() => {});
/** 알림을 눌러 글로 갈 때. 글을 보는 데 지장이 없어 실패해도 알리지 않는다 */
export function markRead(id: string): void { reading = readNotification(id).catch(() => {}); }
export async function markAllRead(): Promise<boolean> {
  const ok = await attempt(readAllNotifications);
  if (ok) {
    setUnread(0);
    void countUnreadInbox(); // 서버가 알림함의 커뮤니티 알림도 읽은 것으로 바꾼다
  }
  return ok;
}
