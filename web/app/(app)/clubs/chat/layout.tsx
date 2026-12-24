"use client";

import Link from "next/link";
import { ChatFrame } from "@/components/chat/ChatFrame";
import { Consent } from "@/components/community/Consent";
import ui from "@/components/ui.module.css";
import { useMe } from "@/lib/me";
import { CLUB_CHAT } from "../service";

// 채팅은 커뮤니티 이용에 동의해야 쓸 수 있다. 방을 바꿔도 왼쪽 목록은 그대로 있다
export default function ClubChatLayout({ children }: { children: React.ReactNode }) {
  if (!useMe().communityConsented) return <Consent />;
  return (
    <ChatFrame home={CLUB_CHAT} empty={<><h2>동아리 사람들과 나눈 이야기가 여기에 모여요</h2><p>내 동아리에서 채팅방에 들어가 보세요.</p><Link href="/clubs/mine" className={ui.btn}>내 동아리 보기</Link></>}>
      {children}
    </ChatFrame>
  );
}
