"use client";

import { Badge, Button, Modal, Paper, Table, TextInput } from "@mantine/core";
import { useParams } from "next/navigation";
import { useCallback, useState } from "react";
import { closeGameRoom, dismissGameReports, getAdminGameRoom } from "@/lib/api";
import { GAME_INFO, resultLine } from "@/lib/game";
import { AdminLink as Link } from "../../AdminLink";
import { refreshPending } from "../../AdminNav";
import { useAct } from "../../clubs/useAct";
import { Facts } from "../../members/[id]/Facts";
import { fullTime } from "../../members/format";
import s from "../../members/members.module.css";
import { REASONS } from "../../reports/ReportDetail";
import { useLoad } from "../../useLoad";

/** 방 하나. 방에서 쓴 이름이 어느 학생인지는 여기에서만 보인다 */
export default function AdminGameRoomPage() {
  const { id } = useParams<{ id: string }>(), { data, error, reload } = useLoad(useCallback(() => getAdminGameRoom(id), [id])), { act, busy } = useAct();
  const [closing, setClosing] = useState(false), [reason, setReason] = useState("");
  if (error) return <div role="alert"><p>{error}</p><Button component={Link} href="/admin/games" variant="default">미니게임으로</Button></div>;
  if (!data) return <p role="status">불러오고 있어요</p>;
  const { room, setup, participants, spins, reports } = data;
  async function close(e: React.FormEvent) {
    e.preventDefault();
    if (!(await act(() => closeGameRoom(id, reason), "방을 닫았어요"))) return;
    setClosing(false);
    refreshPending();
    await reload();
  }
  async function dismiss() {
    await act(() => dismissGameReports(id), "문제없음으로 뒀어요");
    refreshPending();
    await reload();
  }
  return (
    <>
      <Link href="/admin/games" className={s.back}>미니게임으로</Link>
      <div className={s.head}>
        <h1>{room.name}</h1><Badge color={room.closed ? "gray" : "green"}>{room.closed ? "닫혔어요" : "열려 있어요"}</Badge>
        {room.closed ? null : <div className={s.acts}><Button color="crimson" onClick={() => setClosing(true)}>방 닫기</Button></div>}
      </div>
      <Paper withBorder component="section" className={s.panel}>
        <h2>방 정보</h2>
        <Facts items={[["방 코드", room.code], ["연 학생", room.studentId ? `${room.studentId} ${room.studentName}` : "탈퇴한 학생"], ["연 때", fullTime(room.createdAt)], ["게임", GAME_INFO[room.game].name], ["지금 있는 사람", `${room.participantCount}명`], ["구경하는 사람", `${room.watcherCount}명`], ["돌린 횟수", `${room.spinCount}번`],
          ["적은 룰렛 항목", setup.wheel.items.map((it) => it.name).join(", ")], ["적은 사다리 결과", setup.ladder.outcomes.join(", ")], ...(room.closeReason ? [["닫은 까닭", room.closeReason] as [string, string]] : [])]} />
      </Paper>
      <Paper withBorder component="section" className={s.panel}>
        <h2>받은 신고 {reports.length}건</h2>
        {reports.length ? <ul className={s.list}>{reports.map((it, i) => <li key={i}><strong>{REASONS[it.reason]}</strong> {it.handledAt ? null : <Badge color="orange">처리 전</Badge>}{it.detail ? <p>{it.detail}</p> : null}<p className={s.meta}>신고한 학생 {it.studentId} {it.studentName} · {fullTime(it.createdAt)}{it.handledAt ? ` · ${it.handledBy} 님이 ${fullTime(it.handledAt)}에 처리했어요` : ""}</p></li>)}</ul> : <p className={s.empty}>받은 신고가 없어요</p>}
        {room.openReportCount ? <Button variant="default" disabled={busy} onClick={() => void dismiss()}>문제없음</Button> : null}
      </Paper>
      <Paper withBorder component="section" className={s.panel}>
        <h2>방에서 쓴 이름</h2>
        <div className={s.scroll}><Table className={s.table}><Table.Thead><Table.Tr>{["이름", "학생", "들어온 때", "나간 때"].map((it) => <Table.Th key={it}>{it}</Table.Th>)}</Table.Tr></Table.Thead><Table.Tbody>
          {participants.map((it) => <Table.Tr key={it.studentId}><Table.Td>{it.nickname}</Table.Td><Table.Td>{it.studentId} {it.studentName}</Table.Td><Table.Td>{fullTime(it.joinedAt)}</Table.Td><Table.Td>{it.leftAt ? fullTime(it.leftAt) : "–"}</Table.Td></Table.Tr>)}
        </Table.Tbody></Table></div>
        <p className={s.meta}>실제 학생은 관리자에게만 보여요. 방에서는 서로 적은 이름만 보여요.</p>
      </Paper>
      <Paper withBorder component="section" className={s.panel}>
        <h2>나온 결과</h2>
        {spins.length ? <div className={s.scroll}><Table className={s.table}><Table.Thead><Table.Tr>{["번째", "게임", "결과", "때"].map((it) => <Table.Th key={it}>{it}</Table.Th>)}</Table.Tr></Table.Thead><Table.Tbody>
          {spins.map((it) => <Table.Tr key={it.number}><Table.Td>{it.number}번째</Table.Td><Table.Td>{GAME_INFO[it.game].name}</Table.Td><Table.Td className={s.text}>{resultLine(it)}</Table.Td><Table.Td>{fullTime(it.startsAt)}</Table.Td></Table.Tr>)}
        </Table.Tbody></Table></div> : <p className={s.empty}>아직 돌리기 전이에요</p>}
      </Paper>
      <Modal opened={closing} onClose={() => setClosing(false)} title="방을 닫을까요?" centered closeButtonProps={{ "aria-label": "닫기" }}>
        <form className={s.form} onSubmit={(e) => void close(e)}>
          <div>들어와 있는 {room.participantCount}명에게 바로 &quot;닫힌 방이에요&quot;가 보여요. 닫은 방은 다시 열 수 없어요.</div>
          <TextInput label="까닭" required maxLength={100} placeholder="예: 다른 학생을 놀리는 이름이 있어요" description="방장에게 보여요" inputWrapperOrder={["label", "input", "description", "error"]} value={reason} onChange={(e) => setReason(e.currentTarget.value)} />
          <div className={s.confirm}><Button variant="default" onClick={() => setClosing(false)}>닫기</Button><Button type="submit" loading={busy} disabled={!reason.trim()}>방 닫기</Button></div>
        </form>
      </Modal>
    </>
  );
}
