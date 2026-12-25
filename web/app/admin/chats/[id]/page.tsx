"use client";

import { Badge, Button, Paper, Table } from "@mantine/core";
import Link from "next/link";
import { useParams } from "next/navigation";
import { useCallback, useState } from "react";
import { Attachments } from "@/components/community/Attachments";
import { adminChatPhotoUrl, getAdminChatMessages, getAdminChatRoom, type AdminChatMessage, type AdminChatMessages } from "@/lib/api";
import { toastError } from "@/lib/toast";
import { Deleted } from "../../members/Deleted";
import { fullTime } from "../../members/format";
import s from "../../members/members.module.css";
import { isMarketRoom, ROOMS } from "../../reports/ReportDetail";
import { useFail, useLoad } from "../../useLoad";

const MOVES = { JOINED: "들어왔어요", LEFT: "나갔어요" };

function Message({ message: m }: { message: AdminChatMessage }) {
  const sender = m.memberId ? <Link href={`/admin/members/${m.memberId}`}>{m.studentId} {m.name}</Link> : "탈퇴한 학생";
  if (m.type !== "MESSAGE") return <li><p className={s.meta}>{fullTime(m.createdAt)} · {m.type === "NOTICE" ? <>{m.memberId ? <>{sender} 님이 </> : null}{m.content}</> : <>{sender} 님이 {MOVES[m.type]}</>}</p></li>;
  return (
    <li data-hidden={m.hidden || undefined}>
      <p className={s.meta}>{sender} · {fullTime(m.createdAt)} {m.hidden ? <Badge color="crimson">숨긴 메시지</Badge> : null}</p>
      {m.content ? <p>{m.content}</p> : null}
      <Attachments files={m.files} urlOf={(fileId) => adminChatPhotoUrl(m.id, fileId)} />
    </li>
  );
}

function Log({ roomId, latest }: { roomId: string; latest: AdminChatMessages }) {
  const [{ messages, hasMore }, setLog] = useState(latest), [busy, setBusy] = useState(false);
  const fail = useFail();
  async function loadOlder() {
    setBusy(true);
    try {
      const older = await getAdminChatMessages(roomId, messages[0].seq);
      setLog({ messages: [...older.messages, ...messages], hasMore: older.hasMore });
    } catch (err) {
      const message = fail(err);
      if (message) toastError(message);
    }
    setBusy(false);
  }
  if (!messages.length) return <p className={s.empty}>아직 대화하기 전이에요</p>;
  return (
    <>
      {hasMore ? <Button variant="default" disabled={busy} onClick={() => void loadOlder()}>이전 메시지 보기</Button> : null}
      <ol className={s.list} aria-label="전체 대화">{messages.map((m) => <Message key={m.id} message={m} />)}</ol>
    </>
  );
}

/** 채팅방 하나. 열 때마다 관리 기록에 남는다. */
export default function ChatPage() {
  const { id } = useParams<{ id: string }>();
  const { data, error } = useLoad(useCallback(() => getAdminChatRoom(id), [id]));
  if (error) return <div role="alert"><p>{error}</p><Button component={Link} href="/admin/chats" variant="default">채팅 목록으로</Button></div>;
  if (!data) return <p role="status">불러오고 있어요</p>;
  const { room, label, post, participants, withdrawn, latest } = data;
  return (
    <>
      <Link href="/admin/chats" className={s.back}>채팅 목록으로</Link>
      <div className={s.head}><h1>{room.title}</h1><span>{ROOMS[room.kind]}</span></div>
      {isMarketRoom(room.kind) || label ? <Paper withBorder component="section" className={s.panel}>
        <h2>{isMarketRoom(room.kind) ? "연결된 장터 글" : room.kind === "CLUB_GROUP" ? "동아리" : "분반"}</h2>
        {!isMarketRoom(room.kind) ? <p className={s.answer}>{label}</p> : post ? <><Link href={`/admin/market/${room.targetId}`} className={s.back}>{post.title}</Link> {post.hidden ? <Badge color="crimson">숨긴 글</Badge> : null} {post.deletedAt ? <Deleted at={post.deletedAt} /> : null}<p className={s.answer}>{post.content}</p></>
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
