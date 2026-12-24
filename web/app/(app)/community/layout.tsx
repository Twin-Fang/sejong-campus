"use client";

import { Consent } from "@/components/community/Consent";
import { useMe } from "@/lib/me";

// 커뮤니티 이용에 동의하기 전에는 어느 주소로 들어와도 동의 화면이 먼저 나온다
export default function CommunityLayout({ children }: { children: React.ReactNode }) {
  return useMe().communityConsented ? children : <Consent />;
}
