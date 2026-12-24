"use client";

import { Consent } from "@/components/community/Consent";
import { useMe } from "@/lib/me";

// 판매 글은 커뮤니티 글이라 커뮤니티 이용에 동의해야 볼 수 있다
export default function MarketLayout({ children }: { children: React.ReactNode }) {
  return useMe().communityConsented ? children : <Consent />;
}
