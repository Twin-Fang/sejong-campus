"use client";

import { useRouter } from "next/navigation";
import { use, useEffect, useState } from "react";
import { ChatRoom } from "@/components/chat/ChatRoom";
import { GatherStrip } from "@/components/gather/GatherStrip";
import { getGathering, type ChatRoomKind, type Gathering } from "@/lib/api";
import { CHAT, CHAT_HOMES, roomHref } from "@/lib/chat";
import { useChatRoom } from "@/lib/useChatRoom";

const LEAVE: Partial<Record<ChatRoomKind, string>> = {
  FRIEND_DIRECT: "지난 대화는 다시 볼 수 없어요. 친구 목록에서 다시 대화할 수 있어요.",
  COURSE_GROUP: "지난 대화는 다시 볼 수 없어요. 과목 채팅방에는 언제든 다시 들어올 수 있어요.",
  GATHER_GROUP: "참여도 함께 취소하고 지난 대화는 다시 볼 수 없어요. 자리가 있으면 글에서 다시 참여할 수 있어요.",
  SUPPORT_GROUP: "지난 대화는 다시 볼 수 없어요. 세종캠퍼스에서 새 메시지를 보내면 다시 보여요.",
  TEAM_GROUP: "지난 대화는 다시 볼 수 없어요. 초대 링크가 있으면 다시 들어올 수 있어요.",
};

/** 같이 하기의 방 위에 붙는 글 요약. 참여와 때가 바뀌면 안내가 와서, 안내가 올 때마다 다시 받는다 */
function GatherTop({ id, roomId, news }: { id: string; roomId: string; news?: string }) {
  const [item, setItem] = useState<Gathering | null>(null);
  useEffect(() => {
    let alive = true;
    // 지웠거나 숨긴 글이면 요약 없이 대화만 보인다
    getGathering(id).then((it) => { if (alive) setItem(it.item); }, () => { if (alive) setItem(null); });
    return () => { alive = false; };
  }, [id, news]);
  return item ? <GatherStrip item={item} roomId={roomId} /> : null;
}

/** 친구, 과목, 팀, 같이 하기, 세종캠퍼스의 채팅방. 알림은 모든 방을 이 주소로 열어서 장터와 동아리의 방이면 그 서비스로 넘겨 준다 */
function Room({ roomId }: { roomId: string }) {
  const chat = useChatRoom(roomId), router = useRouter(), room = chat.detail?.room, moved = room && CHAT_HOMES[room.kind] !== CHAT ? roomHref(room) : null;
  useEffect(() => { if (moved) router.replace(moved); }, [moved, router]);
  return moved ? null : <ChatRoom chat={chat} home={CHAT} top={room?.kind === "GATHER_GROUP" ? <GatherTop id={room.targetId} roomId={roomId} news={chat.messages.findLast((it) => it.type !== "MESSAGE")?.id} /> : null} leaveDesc={(room && LEAVE[room.kind]) ?? ""} />;
}

export default function ChatRoomPage({ params }: { params: Promise<{ roomId: string }> }) {
  const { roomId } = use(params);
  return <Room key={roomId} roomId={roomId} />;
}
