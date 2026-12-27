"use client";

import { usePathname } from "next/navigation";
import { useEffect } from "react";
import { isPlace } from "@/components/Nav";
import { serviceOf } from "@/components/service";
import { CHAT, connectChat } from "@/lib/chat";
import { useMaybeMe } from "@/lib/me";

/** 채팅 화면이나 채팅이 있는 서비스 안에 있는 동안 실시간 연결을 유지한다. 커뮤니티 이용에 동의해야 쓸 수 있다 */
export function ChatLive() {
  const me = useMaybeMe(), path = usePathname(), scope = isPlace(path, CHAT) ? "ALL" : serviceOf(path)?.tabs.find((it) => it.chat)?.chat;
  const memberId = scope && me?.communityConsented ? me.id : null;
  useEffect(() => (memberId && scope ? connectChat(memberId, scope) : undefined), [memberId, scope]);
  return null;
}
