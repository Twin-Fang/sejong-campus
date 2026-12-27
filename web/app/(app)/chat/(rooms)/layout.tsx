"use client";

import Link from "next/link";
import { ChatFrame } from "@/components/chat/ChatFrame";
import c from "@/components/community/community.module.css";
import { Icon } from "@/components/Icon";
import ui from "@/components/ui.module.css";
import { getFriendRequests } from "@/lib/api";
import { CHAT } from "@/lib/chat";
import { useLoad } from "@/lib/useLoad";

/** 받은 요청이 있으면 점을 찍는다. 점은 없어도 쓰는 데 지장이 없어 실패해도 알리지 않는다 */
function FriendsLink() {
  const received = useLoad(getFriendRequests).value?.received.length;
  return <Link href="/friends" className={c.iconButton} data-new={received ? "" : undefined} aria-label={received ? `친구, 받은 요청 ${received}개` : "친구"}><Icon name="people" size={20} /></Link>;
}

// 방을 바꿔도 왼쪽 목록은 그대로 있다
export default function ChatRoomsLayout({ children }: { children: React.ReactNode }) {
  return (
    <ChatFrame home={CHAT} tools={<><FriendsLink /><Link href="/chat/new" className={c.iconButton} aria-label="팀 채팅방 만들기"><Icon name="plus" size={20} /></Link></>}
      empty={<><h2>팀플 채팅을 여기에서 시작해요</h2><p>전화번호를 알려 주지 않아도 대화할 수 있어요.</p><Link href="/chat/new" className={ui.btn}>팀 채팅방 만들기</Link></>}>
      {children}
    </ChatFrame>
  );
}
