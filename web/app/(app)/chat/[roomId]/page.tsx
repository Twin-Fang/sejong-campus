"use client";

import { useRouter } from "next/navigation";
import { use, useEffect, useState } from "react";
import { Consent } from "@/components/community/Consent";
import { LoadFailed, Missing } from "@/components/state/AppStates";
import { ApiError, getChatRoom } from "@/lib/api";
import { CHAT_HOMES } from "@/lib/chat";
import { reasonOf } from "@/lib/community";
import { useMe } from "@/lib/me";

/** 알림이 여는 주소. 방이 딸린 서비스의 채팅으로 넘겨 준다 */
export default function ChatLinkPage({ params }: { params: Promise<{ roomId: string }> }) {
  const { roomId } = use(params), router = useRouter(), consented = useMe().communityConsented;
  const [error, setError] = useState<unknown>(null);
  useEffect(() => {
    if (consented) getChatRoom(roomId).then(({ room }) => router.replace(`${CHAT_HOMES[room.kind]}/${room.id}`), setError);
  }, [roomId, consented, router]);
  if (!consented) return <Consent />;
  if (error instanceof ApiError && (error.status === 404 || error.status === 400)) return <Missing title="채팅방을 찾지 못했어요" />;
  return error ? <LoadFailed title="채팅을 불러오지 못했어요" desc={reasonOf(error)} /> : null;
}
