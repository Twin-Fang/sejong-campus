"use client";

import Link from "next/link";
import { usePathname } from "next/navigation";
import { useEffect } from "react";
import { Icon } from "@/components/Icon";
import { isPlace } from "@/components/Nav";
import n from "@/components/notifications/notifications.module.css";
import { CHAT, clearUnread, refreshUnread, useChatRooms } from "@/lib/chat";
import { useOnReturn } from "@/lib/inbox";
import { useMaybeMe } from "@/lib/me";

const nothing = () => {};

/** 머리줄의 채팅 단추. 어느 서비스의 방이든 안 읽은 메시지가 있으면 점을 찍는다. 로그인하기 전에는 없다 */
export function ChatButton() {
  const path = usePathname(), me = useMaybeMe(), { unread } = useChatRooms(), id = me?.communityConsented ? me.id : null;
  useEffect(() => { if (id) void refreshUnread(); else clearUnread(); }, [id, path]);
  useOnReturn(id ? refreshUnread : nothing);
  if (!me) return null;
  return <span className={n.box}><Link href={CHAT} className={`hit ${n.bell}`} data-new={unread ? "" : undefined} aria-label={unread ? "채팅, 새 메시지가 있어요" : "채팅"} aria-current={isPlace(path, CHAT) ? "page" : undefined}><Icon name="talk" /></Link></span>;
}
