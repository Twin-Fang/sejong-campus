import { Badge, Button, Table, Textarea, TextInput } from "@mantine/core";
import Link from "next/link";
import { useCallback, useEffect, useRef, useState } from "react";
import { clubLeaderApi, getAdminChatMessages, type AdminChatMessages } from "@/lib/api";
import { refreshPending } from "../AdminNav";
import { Log } from "../chats/Log";
import { Form, Panel, Waiting } from "../clubs/[id]/parts";
import { useAct } from "../clubs/useAct";
import { fullTime } from "../members/format";
import s from "../members/members.module.css";
import { useLoad } from "../useLoad";
import { Audience, audienceLabel, EVERYONE, useAudienceCount } from "./Audience";

const REFRESH_MS = 5000;

function RoomForm({ onDone, onClose }: { onDone: (id: string) => void; onClose: () => void }) {
  const [name, setName] = useState(""), [audience, setAudience] = useState(EVERYONE), count = useAudienceCount(audience), { busy, act, ask, dialog } = useAct();
  const create = () => ask({
    title: `회장단 ${count!.memberCount}명과 채팅방을 열까요?`, desc: `동아리 ${count!.clubCount}곳의 회장단이 바로 들어와요. 회장단이 바뀌면 들어 있는 사람도 함께 바뀌어요.`, label: "채팅방 열기",
    run: async () => { await act(async () => { const room = await clubLeaderApi.createRoom({ name: name.trim(), audience }); onDone(room.id); }, "채팅방을 열었어요"); },
  });
  return (
    <>
      <Form title="채팅방 열기" about="세종캠퍼스 이름으로 이야기해요. 동아리를 한 곳만 고르면 그 동아리와의 문의방이 돼요." submit={count?.memberCount ? `${count.memberCount}명과 채팅방 열기` : "채팅방 열기"} busy={busy} ready={!!name.trim() && !!count?.memberCount} onSubmit={create} onClose={onClose}>
        <TextInput label="채팅방 이름" required maxLength={30} value={name} onChange={(e) => setName(e.target.value)} />
        <Audience value={audience} count={count} onChange={setAudience} />
      </Form>
      {dialog}
    </>
  );
}

/** 연 방의 대화. 보고 있는 동안 새 메시지를 이어 받고 읽은 것으로 한다 */
function Conversation({ id, chatRoomId, closed }: { id: string; chatRoomId: string; closed: boolean }) {
  const { data: latest, error, reload } = useLoad(useCallback(() => getAdminChatMessages(chatRoomId, Number.MAX_SAFE_INTEGER), [chatRoomId]));
  const [text, setText] = useState(""), { busy, act } = useAct(), box = useRef<HTMLDivElement>(null), sending = useRef<{ content: string; id: string } | null>(null);
  useEffect(() => {
    const timer = setInterval(() => { if (document.visibilityState === "visible") void reload(); }, REFRESH_MS);
    return () => clearInterval(timer);
  }, [reload]);
  const last = lastSeq(latest);
  useEffect(() => {
    if (!last) return;
    if (box.current) box.current.scrollTop = box.current.scrollHeight;
    clubLeaderApi.read(id, last).then(refreshPending, () => {});
  }, [id, last]);
  if (!latest) return <Waiting error={error} />;
  async function send() {
    const content = text.trim();
    // 보내졌는지 모른 채 다시 보내도 한 번만 남게 한다
    if (sending.current?.content !== content) sending.current = { content, id: crypto.randomUUID() };
    const { id: clientMessageId } = sending.current;
    if (!await act(() => clubLeaderApi.send(id, { clientMessageId, content }))) return;
    sending.current = null;
    setText("");
    await reload();
  }
  return (
    <>
      <div ref={box} style={{ maxHeight: "50vh", overflowY: "auto" }} tabIndex={0} role="log" aria-label="대화"><Log roomId={chatRoomId} latest={latest} /></div>
      {closed ? <p className={s.meta}>닫은 채팅방이에요. 지난 대화는 볼 수 있어요.</p> : (
        <form className={s.form} style={{ marginTop: 16 }} onSubmit={(e) => { e.preventDefault(); if (text.trim() && !busy) void send(); }}>
          <Textarea label="메시지" description="회장단에게는 세종캠퍼스로 보여요" maxLength={1000} autosize minRows={2} value={text} onChange={(e) => setText(e.target.value)} />
          <div><Button type="submit" loading={busy} disabled={!text.trim()}>보내기</Button></div>
        </form>
      )}
    </>
  );
}
const lastSeq = (log: AdminChatMessages | null) => log?.messages.at(-1)?.seq ?? 0;

function RoomDetail({ id, onBack }: { id: string; onBack: () => void }) {
  const { data: room, error, reload } = useLoad(useCallback(() => clubLeaderApi.getRoom(id), [id])), { busy, act, ask, dialog } = useAct();
  if (!room) return <Waiting error={error} onBack={onBack} />;
  const close = () => ask({ title: "채팅방을 닫을까요?", desc: "아무도 더 보낼 수 없고 다시 열 수 없어요. 지난 대화는 볼 수 있어요.", label: "채팅방 닫기", run: async () => { if (await act(() => clubLeaderApi.closeRoom(id), "채팅방을 닫았어요")) await reload(); } });
  return (
    <>
      <Button variant="default" onClick={onBack}>목록으로</Button>
      <Panel title={room.name}>
        <p className={s.meta}>{audienceLabel(room)} · 지금 {room.memberCount}명</p>
        <div className={s.buttons}><Button component={Link} href={`/admin/chats/${room.chatRoomId}`} variant="default">들어 있는 사람 보기</Button>{room.closed ? null : <Button variant="default" disabled={busy} onClick={close}>채팅방 닫기</Button>}</div>
      </Panel>
      <Panel title="대화"><Conversation key={String(room.closed)} id={id} chatRoomId={room.chatRoomId} closed={room.closed} /></Panel>
      {dialog}
    </>
  );
}

/** 세종캠퍼스와 회장단의 채팅방 */
export function Rooms({ item, open }: { item: string | null; open: (item: string | null) => void }) {
  return item ? <RoomDetail id={item} onBack={() => open(null)} /> : <RoomList open={open} />;
}

function RoomList({ open }: { open: (item: string) => void }) {
  const { data: rooms, error } = useLoad(clubLeaderApi.getRooms), [creating, setCreating] = useState(false);
  if (creating) return <RoomForm onClose={() => setCreating(false)} onDone={open} />;
  return (
    <>
      <div className={s.buttons} style={{ marginBottom: 16 }}><Button onClick={() => setCreating(true)}>채팅방 열기</Button></div>
      {!rooms ? <Waiting error={error} /> : !rooms.length ? <p className={s.empty}>회장단과 채팅방을 열면 여기에 보여요</p> : (
        <div className={s.scroll}>
          <Table className={s.table} verticalSpacing="sm" horizontalSpacing="lg" withTableBorder>
            <Table.Thead><Table.Tr>{["채팅방", "들어 있는 회장단", "사람", "마지막 대화", "처리"].map((it) => <Table.Th key={it}>{it}</Table.Th>)}</Table.Tr></Table.Thead>
            <Table.Tbody>{rooms.map((it) => <Table.Tr key={it.id}><Table.Td className={s.text}>{it.name} {it.unreadCount ? <Badge>새 메시지 {it.unreadCount}</Badge> : null}{it.closed ? <Badge color="gray" variant="light">닫은 채팅방</Badge> : null}</Table.Td><Table.Td className={s.text}>{audienceLabel(it)}</Table.Td><Table.Td>{it.memberCount}명</Table.Td><Table.Td>{fullTime(it.lastMessageAt)}</Table.Td><Table.Td><Button size="compact-md" variant="default" onClick={() => open(it.id)}>열기</Button></Table.Td></Table.Tr>)}</Table.Tbody>
          </Table>
        </div>
      )}
    </>
  );
}
