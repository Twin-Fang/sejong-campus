"use client";

import { use, useEffect, useState } from "react";
import { ChatRoom } from "@/components/chat/ChatRoom";
import { ChatStrip } from "@/components/market/ChatStrip";
import { getMarketItem, type MarketDetail } from "@/lib/api";
import { typeOf } from "@/lib/market";
import { useChatRoom } from "@/lib/useChatRoom";
import { MARKET_CHAT } from "../../service";

function Room({ roomId }: { roomId: string }) {
  const chat = useChatRoom(roomId), room = chat.detail?.room, targetId = room?.targetId;
  const [found, setFound] = useState<MarketDetail | null>(null);
  // 예약, 참여, 나가기는 방에 안내로 남는다. 안내가 올 때마다 글도 다시 받는다
  const news = chat.messages.findLast((it) => it.type !== "MESSAGE")?.id;
  useEffect(() => {
    if (!targetId) return;
    let alive = true;
    // 지웠거나 볼 수 없는 글이면 요약 없이 대화만 보인다
    getMarketItem(targetId).then((it) => { if (alive) setFound(it); }, () => { if (alive) setFound(null); });
    return () => { alive = false; };
  }, [targetId, news]);
  const leaveDesc = room?.peer !== null ? found?.mine && found.item.type === "USED_GOODS" && found.item.status !== "SOLD" ? "지난 대화는 다시 볼 수 없어요. 상대가 글에서 다시 말을 걸면 새로 대화할 수 있어요."
      : "지난 대화는 다시 볼 수 없고, 상대는 메시지를 더 보낼 수 없어요."
    : !found ? "지난 대화는 다시 볼 수 없어요."
    : found.mine ? "내가 올린 글은 그대로 남아요. 글에서 언제든 다시 들어올 수 있어요."
    : `${typeOf(found.item.type).label} 참여도 함께 취소해요. ${found.item.status === "SOLD" ? "모집을 마친 글이라 다시 참여할 수 없어요." : "마감 전에는 다시 참여할 수 있어요."}`;
  return <ChatRoom chat={chat} home={MARKET_CHAT} top={found ? <ChatStrip detail={found} /> : null} leaveDesc={leaveDesc} />;
}

export default function MarketChatRoomPage({ params }: { params: Promise<{ roomId: string }> }) {
  const { roomId } = use(params);
  return <Room key={roomId} roomId={roomId} />;
}
