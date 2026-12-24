"use client";

import { usePathname } from "next/navigation";
import { useEffect } from "react";
import { serviceOf } from "@/components/service";
import { connectChat } from "@/lib/chat";
import { useMaybeMe } from "@/lib/me";

/** 채팅이 있는 서비스 안에 있는 동안 실시간 연결을 유지한다. 커뮤니티 이용에 동의해야 쓸 수 있다 */
export function ChatLive() {
  const me = useMaybeMe(), domain = serviceOf(usePathname())?.tabs.find((it) => it.chat)?.chat;
  const memberId = domain && me?.communityConsented ? me.id : null;
  useEffect(() => (memberId && domain ? connectChat(memberId, domain) : undefined), [memberId, domain]);
  return null;
}
