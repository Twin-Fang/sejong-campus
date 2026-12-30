"use client";

import { Badge, Button, Paper, Table } from "@mantine/core";
import { useParams } from "next/navigation";
import { useCallback, useState } from "react";
import { Button as PlainButton } from "@/components/Button";
import { Dialog } from "@/components/Dialog";
import { closeAdminGathering, getAdminGathering, handleReport, setGatheringHidden, type AdminGathering } from "@/lib/api";
import { hasMet, isFull, kindOf, shareOf, stateOf } from "@/lib/gather";
import { won } from "@/lib/market";
import { toast, toastError } from "@/lib/toast";
import { AdminLink as Link } from "../../AdminLink";
import { refreshPending } from "../../AdminNav";
import { Facts } from "../../members/[id]/Facts";
import { Deleted } from "../../members/Deleted";
import { fullTime } from "../../members/format";
import s from "../../members/members.module.css";
import { REASONS, ROOMS } from "../../reports/ReportDetail";
import { ReporterLink } from "../../reports/ReporterLink";
import { useFail, useLoad } from "../../useLoad";

const ACTIONS: Record<string, string> = { GATHER_HIDE: "글을 숨겼어요", GATHER_RESTORE: "글을 다시 보이게 했어요", GATHER_DISMISS: "신고를 문제없음으로 뒀어요", GATHER_CLOSE: "모집을 끝냈어요" };

/** 그 종류에 있는 값만 보인다 */
function factsOf({ item, major }: AdminGathering): [string, string | number | null][] {
  const { meeting } = kindOf(item.type), taxi = item.type === "TAXI";
  return [
    ["종류", kindOf(item.type).label], ["모으는 방법", item.approval ? "지원받아 고르기" : "바로 참여"], ["모인 인원", `${item.capacity}명 중 ${item.participantCount}명`],
    [taxi ? "떠나는 때" : meeting ? "만나는 때" : "언제까지", fullTime(item.deadline)],
    ...(item.place ? [[meeting ? "만나는 곳" : "모이는 때와 곳", item.place]] as [string, string][] : []),
    ...(item.fare ? [["예상 요금", `${won(item.fare)}${item.participantCount > 1 ? ` · 한 사람 ${won(shareOf(item.fare, item.participantCount))}` : ""}`]] as [string, string][] : []),
    ...(item.courseName ? [["과목", `${item.courseName} ${item.section}분반`], ["보이는 학생", item.sectionOnly ? "같은 분반만" : "모두"]] as [string, string][] : []),
    ...(item.roles.length ? [["찾는 역할", item.roles.map((it) => `${it.name} ${it.count}/${it.capacity}명`).join(", ")]] as [string, string][] : []),
    ["글쓴이 학과", major], ["올린 때", fullTime(item.createdAt)],
  ];
}

/** 같이 하기의 글 하나. 숨기면 처리 전인 신고도 함께 처리한다. */
export default function GatherItemPage() {
  const { id } = useParams<{ id: string }>();
  const { data, error, reload } = useLoad(useCallback(() => getAdminGathering(id), [id]));
  const [busy, setBusy] = useState(false), [closing, setClosing] = useState(false);
  const fail = useFail();
  async function run(action: () => Promise<unknown>, done: string) {
    setBusy(true);
    try {
      await action();
      toast(done);
      refreshPending(); // 신고도 함께 처리했을 수 있으니 건수를 맞춘다
    } catch (err) {
      const message = fail(err, "지금은 처리하지 못했어요. 잠시 뒤 다시 시도해 주세요.");
      if (message) toastError(message);
    }
    await reload();
    setBusy(false);
  }
  if (error) return <div role="alert"><p>{error}</p><Button component={Link} href="/admin/gather" variant="default">같이 하기 목록으로</Button></div>;
  if (!data) return <p role="status">불러오고 있어요</p>;
  const { post, content, participants, removals, reports, rooms, actions } = data, { item, hidden, deletedAt } = post, state = stateOf(item), open = reports.some((it) => !it.handledAt);
  const team = participants.filter((it) => it.selected), waiting = participants.filter((it) => !it.selected);
  const people = (title: string, list: typeof participants, when: string, author: boolean) => (
    <Paper withBorder component="section" className={s.panel}>
      <h2>{title} {list.length + (author ? 1 : 0)}명</h2>
      <div className={s.scroll}>
        <Table className={s.table}>
          <Table.Thead><Table.Tr>{["학생", "학과", ...(item.roles.length ? ["역할"] : []), ...(item.approval && !author ? ["한마디"] : []), when].map((it) => <Table.Th key={it}>{it}</Table.Th>)}</Table.Tr></Table.Thead>
          <Table.Tbody>
            {author ? <Table.Tr><Table.Td><Link href={`/admin/members/${post.memberId}`}>{post.studentId} {post.name}</Link> <Badge color="gray">글쓴이</Badge></Table.Td><Table.Td>{post.major ?? "–"}</Table.Td>{item.roles.length ? <Table.Td>–</Table.Td> : null}<Table.Td>{fullTime(item.createdAt)}</Table.Td></Table.Tr> : null}
            {list.map((p) => <Table.Tr key={p.memberId}><Table.Td><Link href={`/admin/members/${p.memberId}`}>{p.studentId} {p.name}</Link></Table.Td><Table.Td>{p.major ?? "–"}</Table.Td>{item.roles.length ? <Table.Td>{p.role ?? "–"}</Table.Td> : null}{item.approval && !author ? <Table.Td className={s.text}>{p.message}</Table.Td> : null}<Table.Td>{fullTime(p.joinedAt)}</Table.Td></Table.Tr>)}
          </Table.Tbody>
        </Table>
      </div>
    </Paper>
  );
  return (
    <>
      <Link href="/admin/gather" className={s.back}>같이 하기 목록으로</Link>
      <div className={s.head}>
        <h1>{item.title}</h1>{hidden ? <Badge color="crimson">숨긴 글</Badge> : null}{deletedAt ? <span><Deleted at={deletedAt} /></span> : null}<Badge color={item.closed ? "gray" : "green"}>{state.label}</Badge>
        {deletedAt ? null : (
          <div className={s.acts}>
            {item.finished || hasMet(item) || isFull(item) ? null : <Button variant="default" disabled={busy} onClick={() => setClosing(true)}>모집 끝내기</Button>}
            {hidden ? <Button variant="default" disabled={busy} onClick={() => void run(() => setGatheringHidden(id, false), "다시 보여요")}>다시 보이기</Button> : <Button color="crimson" disabled={busy} onClick={() => void run(() => setGatheringHidden(id, true), "숨겼어요")}>숨기기</Button>}
          </div>
        )}
      </div>
      <Paper withBorder component="section" className={s.panel}><h2>글 정보</h2>{content ? <p className={s.answer}>{content}</p> : null}<Facts items={factsOf(post)} /></Paper>
      <Paper withBorder component="section" className={s.panel}>
        <h2>받은 신고 {reports.length}건</h2>
        {reports.length ? <ul className={s.list}>{reports.map((r, i) => (
          <li key={i}>
            <strong>{REASONS[r.reason]}</strong> {r.handledAt ? null : <Badge color="orange">처리 전</Badge>}
            {r.detail ? <p>{r.detail}</p> : null}
            <p className={s.meta}>신고한 학생 <ReporterLink reporter={r.reporter} /> · {fullTime(r.createdAt)}{r.handledAt ? ` · ${r.handledBy} 님이 ${fullTime(r.handledAt)}에 처리했어요` : ""}</p>
          </li>
        ))}</ul> : <p className={s.empty}>받은 신고가 없어요</p>}
        {open ? <Button variant="default" disabled={busy} onClick={() => void run(() => handleReport({ target: "POST", id }, "DISMISS"), "문제없음으로 뒀어요")}>문제없음</Button> : null}
      </Paper>
      {people("함께하는 학생", team, "참여한 때", true)}
      {item.approval && waiting.length ? people("지원하고 기다리는 학생", waiting, "지원한 때", false) : null}
      {removals.length ? (
        <Paper withBorder component="section" className={s.panel}>
          <h2>글쓴이가 내보낸 기록 {removals.length}건</h2>
          <div className={s.scroll}>
            <Table className={s.table}>
              <Table.Thead><Table.Tr>{["학생", "학과", "내보낸 때", "다시 풀어 준 때"].map((it) => <Table.Th key={it}>{it}</Table.Th>)}</Table.Tr></Table.Thead>
              <Table.Tbody>{removals.map((it, i) => <Table.Tr key={i}><Table.Td>{it.memberId ? <Link href={`/admin/members/${it.memberId}`}>{it.studentId} {it.name}</Link> : "탈퇴한 학생"}</Table.Td><Table.Td>{it.major ?? "–"}</Table.Td><Table.Td>{fullTime(it.removedAt)}</Table.Td><Table.Td>{it.restoredAt ? fullTime(it.restoredAt) : "–"}</Table.Td></Table.Tr>)}</Table.Tbody>
            </Table>
          </div>
        </Paper>
      ) : null}
      <Paper withBorder component="section" className={s.panel}>
        <h2>이 글의 채팅방 {rooms.length}개</h2>
        {rooms.length ? <ul className={s.list}>{rooms.map((r) => (
          <li key={r.id}>
            <Link href={`/admin/chats/${r.id}`}>{r.members ?? "탈퇴한 학생"}{r.memberCount > 3 ? ` 외 ${r.memberCount - 3}명` : ""}</Link>
            <p className={s.meta}>{ROOMS[r.kind]} · {r.lastMessageAt ? `마지막 대화 ${fullTime(r.lastMessageAt)}` : "아직 대화하기 전이에요"}</p>
          </li>
        ))}</ul> : <p className={s.empty}>첫 학생이 함께하면 채팅방이 열려요</p>}
      </Paper>
      <Paper withBorder component="section" className={s.panel}>
        <h2>관리 기록</h2>
        {actions.length ? <ul className={s.list}>{actions.map((it, i) => <li key={i}>{fullTime(it.createdAt)} · {it.adminName} 님이 {ACTIONS[it.type] ?? it.type}</li>)}</ul> : <p className={s.empty}>이 글을 처리하면 누가 언제 했는지 남아요</p>}
      </Paper>
      <Dialog open={closing} onClose={() => setClosing(false)} title="모집을 끝낼까요?"
        actions={<><PlainButton onClick={() => setClosing(false)}>닫기</PlainButton><PlainButton variant="danger" onClick={() => { setClosing(false); void run(() => closeAdminGathering(id), "모집을 끝냈어요"); }}>모집 끝내기</PlainButton></>}>
        다시 열 수 없어요. 함께하는 학생과 채팅방은 그대로 있어요.
      </Dialog>
    </>
  );
}
