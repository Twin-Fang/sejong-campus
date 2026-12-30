"use client";

import { Badge, Button, Paper, Table } from "@mantine/core";
import { useParams } from "next/navigation";
import { useCallback } from "react";
import { getAdminChatRoom } from "@/lib/api";
import { AdminLink as Link } from "../../AdminLink";
import { Deleted } from "../../members/Deleted";
import { fullTime } from "../../members/format";
import s from "../../members/members.module.css";
import { isMarketRoom, ROOMS } from "../../reports/ReportDetail";
import { useLoad } from "../../useLoad";
import { Log } from "../Log";

/** 채팅방 하나. 열 때마다 관리 기록에 남는다. */
export default function ChatPage() {
  const { id } = useParams<{ id: string }>();
  const { data, error } = useLoad(useCallback(() => getAdminChatRoom(id), [id]));
  if (error) return <div role="alert"><p>{error}</p><Button component={Link} href="/admin/chats" variant="default">채팅 목록으로</Button></div>;
  if (!data) return <p role="status">불러오고 있어요</p>;
  const { room, label, post, participants, withdrawn, latest } = data, isPostRoom = isMarketRoom(room.kind) || room.kind === "GATHER_GROUP";
  return (
    <>
      <Link href="/admin/chats" className={s.back}>채팅 목록으로</Link>
      <div className={s.head}><h1>{room.title}</h1><span>{ROOMS[room.kind]}</span></div>
      {room.kind === "CLUB_LEADER_GROUP" ? <Link href={`/admin/club-leaders?tab=rooms&item=${room.targetId}`} className={s.back}>세종캠퍼스 이름으로 메시지 보내기</Link> : room.kind === "SUPPORT_GROUP" ? withdrawn ? null : <Link href={`/admin/support/${room.targetId}`} className={s.back}>세종캠퍼스 이름으로 메시지 보내기</Link> : isPostRoom || label ? <Paper withBorder component="section" className={s.panel}>
        <h2>{isPostRoom ? isMarketRoom(room.kind) ? "연결된 장터 글" : "연결된 같이 하기 글" : room.kind === "CLUB_GROUP" ? "동아리" : "분반"}</h2>
        {!isPostRoom ? <p className={s.answer}>{label}</p> : post ? <><Link href={`/admin/${isMarketRoom(room.kind) ? "market" : "gather"}/${room.targetId}`} className={s.back}>{post.title}</Link> {post.hidden ? <Badge color="crimson">숨긴 글</Badge> : null} {post.deletedAt ? <Deleted at={post.deletedAt} /> : null}<p className={s.answer}>{post.content}</p></>
          : <p className={s.empty}>학생이 탈퇴해서 사라진 글이에요</p>}
      </Paper> : null}
      <Paper withBorder component="section" className={s.panel}>
        <h2>참여자</h2>
        <div className={s.scroll}>
          <Table className={s.table}>
            <Table.Thead><Table.Tr><Table.Th>학생</Table.Th><Table.Th>들어온 때</Table.Th><Table.Th>나간 때</Table.Th></Table.Tr></Table.Thead>
            <Table.Tbody>{participants.map((p) => <Table.Tr key={p.memberId}><Table.Td><Link href={`/admin/members/${p.memberId}`}>{p.studentId} {p.name}</Link></Table.Td><Table.Td>{fullTime(p.joinedAt)}</Table.Td><Table.Td>{p.leftAt ? fullTime(p.leftAt) : "지금 있어요"}</Table.Td></Table.Tr>)}</Table.Tbody>
          </Table>
        </div>
        {withdrawn ? <p className={s.meta}>탈퇴한 학생이 있던 방이에요. 탈퇴하면 이름과 학번을 지워서 대화만 남아요.</p> : null}
      </Paper>
      <Paper withBorder component="section" className={s.panel}><h2>전체 대화</h2><Log roomId={id} latest={latest} /></Paper>
    </>
  );
}
