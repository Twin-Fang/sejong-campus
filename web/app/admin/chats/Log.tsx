"use client";

import { Badge, Button } from "@mantine/core";
import { useState, type ReactNode } from "react";
import { Attachments } from "@/components/community/Attachments";
import { ReactionIcon } from "@/components/chat/Reactions";
import { Sent } from "@/components/emoticon/Sent";
import { adminChatPhotoUrl, getAdminChatMessages, type AdminChatMessage, type AdminChatMessages, REACTIONS } from "@/lib/api";
import { toastError } from "@/lib/toast";
import { AdminLink as Link } from "../AdminLink";
import { fullTime } from "../members/format";
import s from "../members/members.module.css";
import { useFail } from "../useLoad";
import { Shared } from "./Shared";

export const MOVES = { JOINED: "들어왔어요", LEFT: "나갔어요" };

function Message({ message: m }: { message: AdminChatMessage }) {
  const sender = m.adminName ? `세종캠퍼스 (${m.adminName} 님이 보냄)` : m.memberId ? <Link href={`/admin/members/${m.memberId}`}>{m.studentId} {m.name}</Link> : "탈퇴한 학생";
  if (m.type !== "MESSAGE") return <li><p className={s.meta}>{fullTime(m.createdAt)} · {m.type === "NOTICE" ? <>{m.memberId ? <>{sender} 님이 </> : null}{m.content}</> : <>{sender} 님이 {MOVES[m.type]}</>}</p></li>;
  return (
    <li data-hidden={m.hidden || undefined}>
      <p className={s.meta}>{sender} · {fullTime(m.createdAt)} {m.hidden ? <Badge color="crimson">숨긴 메시지</Badge> : null}</p>
      {m.shared ? <Shared shared={m.shared} /> : m.emoticon ? <Sent emoticon={m.emoticon} home="/admin/emoticons" /> : m.content ? <p>{m.content}</p> : null}
      <Attachments files={m.files} urlOf={(fileId) => adminChatPhotoUrl(m.id, fileId)} />
      {m.reactions?.length ? <ul className={s.reactions} aria-label="공감">{m.reactions.map(({ type, count, members }) => <li key={type}><ReactionIcon type={type} size={16} alt={REACTIONS.find((it) => it.type === type)!.name} /><b>{count}</b>{members.map((it) => <Link key={it.memberId} href={`/admin/members/${it.memberId}`}>{it.studentId} {it.name}</Link>)}</li>)}</ul> : null}
    </li>
  );
}

/** 새로 받은 최근 대화에 이미 받은 이전 대화를 잇는다. 그사이에 빠진 것이 있으면 최근 것부터 다시 보인다 */
function connect(now: AdminChatMessages, latest: AdminChatMessages): AdminChatMessages {
  const first = latest.messages[0]?.seq ?? 0, older = now.messages.filter((it) => it.seq < first);
  return older.at(-1)?.seq === first - 1 ? { messages: [...older, ...latest.messages], hasMore: now.hasMore } : latest;
}

/** 대화와 이전 메시지 보기. latest가 바뀌면 새 메시지를 이어 붙인다 */
export function Log({ roomId, latest, children }: { roomId: string; latest: AdminChatMessages; /** 메시지를 그리는 모양. 없으면 기록처럼 한 줄씩 적는다 */ children?: (messages: AdminChatMessage[]) => ReactNode }) {
  const [{ messages, hasMore }, setLog] = useState(latest), [seen, setSeen] = useState(latest), [busy, setBusy] = useState(false);
  const fail = useFail();
  if (seen !== latest) {
    setSeen(latest);
    setLog((now) => connect(now, latest));
  }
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
      {hasMore ? <Button variant="default" style={{ alignSelf: "center", flex: "none" }} disabled={busy} onClick={() => void loadOlder()}>이전 메시지 보기</Button> : null}
      {children ? children(messages) : <ol className={s.list} aria-label="전체 대화">{messages.map((m) => <Message key={m.id} message={m} />)}</ol>}
    </>
  );
}
