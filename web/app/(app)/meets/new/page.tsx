"use client";

import { useRouter, useSearchParams } from "next/navigation";
import { MeetForm } from "@/components/meet/MeetForm";
import { createMeet } from "@/lib/api";
import { MEETS } from "@/lib/meet";

const EMPTY = { name: "", dates: [], startTime: "10:00", endTime: "20:00" };

/** 약속 만들기. 팀 채팅방에서 왔으면(room) 초대 화면에서 그 방에 링크를 보낼 수 있게 이어 준다 */
export default function NewMeetPage() {
  const router = useRouter(), room = useSearchParams().get("room");
  return (
    <MeetForm title="약속 만들기" initial={EMPTY} home={MEETS} submit="만들고 초대하기"
      onSubmit={async (body) => router.replace(`${MEETS}/${(await createMeet(body)).id}/invite${room ? `?room=${encodeURIComponent(room)}` : ""}`)} />
  );
}
