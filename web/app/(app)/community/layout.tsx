"use client";

import { usePathname } from "next/navigation";
import { useEffect } from "react";
import { Consent } from "@/components/community/Consent";
import { useMaybeMe } from "@/lib/me";
import { useInbox } from "@/lib/inbox";
import { COMMUNITY } from "./service";
import { countUnread } from "./unread";

// 커뮤니티 이용에 동의하기 전에는 첫 화면을 뺀 어느 주소로 들어와도 동의 화면이 먼저 나온다. 첫 화면은 로그인하기 전에도 열린다
export default function CommunityLayout({ children, modal }: { children: React.ReactNode; modal: React.ReactNode }) {
  const path = usePathname(), consented = useMaybeMe()?.communityConsented, inbox = useInbox().unread;
  // 화면을 옮길 때와, 머리줄의 알림함에서 읽었을 때 다시 센다
  useEffect(() => { if (consented) void countUnread(); }, [path, consented, inbox]);
  return consented || path === COMMUNITY.tabs[0].href ? <>{children}{modal}</> : <Consent />;
}
