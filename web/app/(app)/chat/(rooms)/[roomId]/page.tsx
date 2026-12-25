"use client";

import { useRouter } from "next/navigation";
import { use, useEffect } from "react";
import { ChatRoom } from "@/components/chat/ChatRoom";
import type { ChatRoomKind } from "@/lib/api";
import { CHAT, CHAT_HOMES, roomHref } from "@/lib/chat";
import { useChatRoom } from "@/lib/useChatRoom";

const LEAVE: Partial<Record<ChatRoomKind, string>> = {
  FRIEND_DIRECT: "지난 대화는 다시 볼 수 없어요. 친구 목록에서 다시 대화할 수 있어요.",
  COURSE_GROUP: "지난 대화는 다시 볼 수 없어요. 과목 채팅방에는 언제든 다시 들어올 수 있어요.",
  TEAM_GROUP: "지난 대화는 다시 볼 수 없어요. 초대 링크가 있으면 다시 들어올 수 있어요.",
};

/** 친구, 과목, 팀의 채팅방. 알림은 모든 방을 이 주소로 열어서 장터와 동아리의 방이면 그 서비스로 넘겨 준다 */
function Room({ roomId }: { roomId: string }) {
  const chat = useChatRoom(roomId), router = useRouter(), room = chat.detail?.room, moved = room && CHAT_HOMES[room.kind] !== CHAT ? roomHref(room) : null;
  useEffect(() => { if (moved) router.replace(moved); }, [moved, router]);
  return moved ? null : <ChatRoom chat={chat} home={CHAT} leaveDesc={(room && LEAVE[room.kind]) ?? ""} />;
}

export default function ChatRoomPage({ params }: { params: Promise<{ roomId: string }> }) {
  const { roomId } = use(params);
  return <Room key={roomId} roomId={roomId} />;
}
