"use client";

import { Consent } from "@/components/community/Consent";
import { useMe } from "@/lib/me";

// 채팅은 커뮤니티 이용에 동의해야 쓸 수 있다
export default function ChatLayout({ children }: { children: React.ReactNode }) {
  return useMe().communityConsented ? children : <Consent />;
}
