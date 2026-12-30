"use client";

import { Button } from "@mantine/core";
import { useParams } from "next/navigation";
import { use, useCallback } from "react";
import { Avatar } from "@/components/Avatar";
import { Icon } from "@/components/Icon";
import { adminPhotoUrl, supportApi } from "@/lib/api";
import { useAdmin } from "../../adminMe";
import { AdminLink as Link } from "../../AdminLink";
import { Conversation } from "../../chats/Conversation";
import { Waiting } from "../../clubs/[id]/parts";
import { useLoad } from "../../useLoad";
import { RefreshList } from "../refreshList";
import s from "../support.module.css";

/** 학생 한 명에게 세종캠퍼스 이름으로 메시지를 보내고 답장을 본다 */
export default function SupportRoomPage() {
  const { memberId } = useParams<{ memberId: string }>(), refreshList = use(RefreshList), { can } = useAdmin();
  const { data: room, error, reload } = useLoad(useCallback(() => supportApi.getRoom(memberId), [memberId]));
  const onChange = useCallback(() => Promise.all([reload(), refreshList()]), [reload, refreshList]);
  if (!room) return <section className={s.nothing}><Waiting error={error} /></section>;
  return (
    <section className={s.room} aria-label={`${room.name} 님과의 대화`}>
      <header className={s.head}>
        <Link href="/admin/support" className={s.back} aria-label="학생 메시지 목록으로"><Icon name="left" size={22} /></Link>
        <Avatar code={room.avatar} photo={adminPhotoUrl(room.photoUrl)} size={40} />
        <div><h2>{room.name}</h2><p>{[room.studentId, room.major, room.grade && `${room.grade}학년`].filter(Boolean).join(" · ")}</p></div>
        {can("MEMBER_VIEW") ? <Button component={Link} href={`/admin/members/${memberId}`} variant="default" style={{ flex: "none" }}>회원 정보 보기</Button> : null}
      </header>
      {room.left ? <p className={s.left}>학생이 채팅방에서 나갔어요. 메시지를 보내면 학생의 채팅에 다시 보여요.</p> : null}
      <Conversation key={memberId} id={memberId} chatRoomId={room.chatRoomId} api={supportApi} onChange={onChange} />
    </section>
  );
}
