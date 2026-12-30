"use client";

import { Button, Paper, Table } from "@mantine/core";
import { useParams } from "next/navigation";
import { useCallback, useState } from "react";
import { closeQuizRoom, dismissQuizRoomReports, getAdminQuizRoom, type AdminQuizRoom } from "@/lib/api";
import { AdminLink as Link } from "../../../AdminLink";
import { refreshPending } from "../../../AdminNav";
import { useAct } from "../../../clubs/useAct";
import { Facts } from "../../../members/[id]/Facts";
import { fullTime } from "../../../members/format";
import s from "../../../members/members.module.css";
import { useLoad } from "../../../useLoad";
import { Questions, ReasonModal, Reports, RoomState, studentOf } from "../../parts";

const nowText = ({ phase, number }: AdminQuizRoom) => ({ LOBBY: "대기실이에요", READY: `${number}번 문제가 곧 나와요`, QUESTION: `${number}번 문제를 풀고 있어요`, REVEAL: `${number}번 문제의 정답을 보고 있어요`, FINISHED: "마지막 순위를 보고 있어요", CLOSED: "닫혔어요" })[phase];

/** 방 하나. 방에서 쓴 이름이 어느 학생인지는 여기에서만 보인다 */
export default function AdminQuizRoomPage() {
  const { id } = useParams<{ id: string }>(), { data, error, reload } = useLoad(useCallback(() => getAdminQuizRoom(id), [id])), { act, busy } = useAct(), [closing, setClosing] = useState(false);
  if (error) return <div role="alert"><p>{error}</p><Button component={Link} href="/admin/quizzes" variant="default">퀴즈로</Button></div>;
  if (!data) return <p role="status">불러오고 있어요</p>;
  const { room, players, questions, reports } = data;
  async function run(action: () => Promise<unknown>, done: string) {
    if (await act(action, done)) setClosing(false);
    refreshPending();
    await reload();
  }
  return (
    <>
      <Link href="/admin/quizzes" className={s.back}>퀴즈로</Link>
      <div className={s.head}><h1>{room.name}</h1><RoomState phase={room.phase} />{room.phase === "CLOSED" ? null : <div className={s.acts}><Button color="crimson" onClick={() => setClosing(true)}>방 닫기</Button></div>}</div>
      <Paper withBorder component="section" className={s.panel}>
        <h2>방 정보</h2>
        <Facts items={[["방 코드", room.code], ["연 학생", studentOf(room)], ["연 때", fullTime(room.createdAt)], ["지금", nowText(room)], ["퀴즈", room.quizTitle], ["이름 설정", room.nicknameAllowed ? "별명도 가능" : "실명만"], ["방장", room.hostPlays ? "함께 풀어요" : "진행만 해요"], ["함께하는 사람", `${room.playerCount}명`], ["구경하는 사람", `${room.watcherCount}명`], ["푼 횟수", `${room.round}번째`], ...(room.closeReason ? [["닫은 까닭", room.closeReason] as [string, string]] : [])]} />
        {room.quizId ? <p className={s.meta}><Link href={`/admin/quizzes/${room.quizId}`}>이 방의 퀴즈 보기</Link></p> : null}
      </Paper>
      <Reports reports={reports} busy={busy} onDismiss={() => void run(() => dismissQuizRoomReports(id), "문제없음으로 뒀어요")} />
      <Paper withBorder component="section" className={s.panel}>
        <h2>방에서 쓴 이름</h2>
        {players.length ? <div className={s.scroll}><Table className={s.table}><Table.Thead><Table.Tr>{["차례", "이름", "학생", "맞힌 문제", "들어온 때", "나간 때"].map((it) => <Table.Th key={it}>{it}</Table.Th>)}</Table.Tr></Table.Thead><Table.Tbody>
          {players.map((it) => <Table.Tr key={`${it.round}${it.studentId}`}><Table.Td>{it.round}번째</Table.Td><Table.Td>{it.name}</Table.Td><Table.Td>{it.studentId} {it.studentName}</Table.Td><Table.Td>{it.correctCount}개</Table.Td><Table.Td>{fullTime(it.joinedAt)}</Table.Td><Table.Td>{it.leftAt ? fullTime(it.leftAt) : "–"}</Table.Td></Table.Tr>)}
        </Table.Tbody></Table></div> : <p className={s.empty}>아직 들어온 사람이 없어요</p>}
        <p className={s.meta}>실제 학생은 관리자에게만 보여요. 방에서는 서로 적은 이름만 보여요.</p>
      </Paper>
      <Questions place="room" id={id} questions={questions} />
      {closing ? <ReasonModal title="방을 닫을까요?" desc={`들어와 있는 ${room.playerCount}명에게 바로 "닫힌 방이에요"가 보여요. 닫은 방은 다시 열 수 없어요.`} placeholder="예: 다른 학생을 놀리는 이름이 있어요" to="방장" label="방 닫기" busy={busy} onSubmit={(reason) => void run(() => closeQuizRoom(id, reason), "방을 닫았어요")} onClose={() => setClosing(false)} /> : null}
    </>
  );
}
