"use client";

import { usePathname } from "next/navigation";
import { useEffect } from "react";
import { Consent } from "@/components/community/Consent";
import { setTabDot } from "@/components/service";
import { getUnreadCount } from "@/lib/api";
import { useMe } from "@/lib/me";
import { ACTIVITY } from "./service";

// 커뮤니티 이용에 동의하기 전에는 어느 주소로 들어와도 동의 화면이 먼저 나온다
export default function CommunityLayout({ children }: { children: React.ReactNode }) {
  const path = usePathname(), consented = useMe().communityConsented;
  // 화면을 옮길 때마다 다시 센다. 점은 없어도 쓰는 데 지장이 없어 실패하면 그대로 둔다
  useEffect(() => {
    if (consented) getUnreadCount().then(({ count }) => setTabDot(ACTIVITY, count > 0)).catch(() => {});
  }, [path, consented]);
  return consented ? children : <Consent />;
}
