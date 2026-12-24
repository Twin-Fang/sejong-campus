"use client";

import { usePathname } from "next/navigation";
import { useEffect } from "react";
import { serviceOf } from "@/components/service";
import { connectChat } from "@/lib/chat";
import { useMaybeMe } from "@/lib/me";

/** 채팅이 있는 서비스 안에 있는 동안 실시간 연결을 유지한다. 커뮤니티 이용에 동의해야 쓸 수 있다 */
export function ChatLive() {
  const me = useMaybeMe(), hasChat = !!serviceOf(usePathname())?.tabs.some((it) => it.chat);
  const memberId = hasChat && me?.communityConsented ? me.id : null;
  useEffect(() => (memberId ? connectChat(memberId) : undefined), [memberId]);
  return null;
}
