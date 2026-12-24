"use client";

import { use } from "react";
import { ChatRoom } from "@/components/chat/ChatRoom";
import { useChatRoom } from "@/lib/useChatRoom";
import { CLUB_CHAT } from "../../service";

function Room({ roomId }: { roomId: string }) {
  return <ChatRoom chat={useChatRoom(roomId)} home={CLUB_CHAT} leaveDesc="지난 대화는 다시 볼 수 없어요. 동아리의 채팅방 목록에서 언제든 다시 들어올 수 있어요." />;
}

export default function ClubChatRoomPage({ params }: { params: Promise<{ roomId: string }> }) {
  const { roomId } = use(params);
  return <Room key={roomId} roomId={roomId} />;
}
