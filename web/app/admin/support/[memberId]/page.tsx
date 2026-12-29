"use client";

import { Button } from "@mantine/core";
import Link from "next/link";
import { useParams } from "next/navigation";
import { useCallback } from "react";
import { supportApi } from "@/lib/api";
import { Conversation } from "../../chats/Conversation";
import { Panel, Waiting } from "../../clubs/[id]/parts";
import s from "../../members/members.module.css";
import { useLoad } from "../../useLoad";

/** 학생 한 명에게 세종캠퍼스 이름으로 메시지를 보내고 답장을 본다 */
export default function SupportRoomPage() {
  const { memberId } = useParams<{ memberId: string }>();
  const { data: room, error, reload } = useLoad(useCallback(() => supportApi.getRoom(memberId), [memberId]));
  if (!room) return <Waiting error={error} />;
  return (
    <>
      <Link href="/admin/support" className={s.back}>학생 메시지 목록으로</Link>
      <div className={s.head}><h1>{room.name}</h1><span>{room.studentId}</span><div className={s.acts}><Button component={Link} href={`/admin/members/${memberId}`} variant="default">회원 정보 보기</Button></div></div>
      <Panel title="대화">
        {room.left ? <p className={s.meta}>학생이 채팅방에서 나갔어요. 메시지를 보내면 학생의 채팅에 다시 보여요.</p> : null}
        <Conversation id={memberId} chatRoomId={room.chatRoomId} hint="학생에게는 세종캠퍼스로 보이고, 학생이 답장할 수 있어요" api={supportApi} onSent={reload} />
      </Panel>
    </>
  );
}
