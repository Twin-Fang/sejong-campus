"use client";

import { Badge, Button, Paper, Table } from "@mantine/core";
import Link from "next/link";
import { useParams } from "next/navigation";
import { useCallback, useState } from "react";
import { Attachments } from "@/components/community/Attachments";
import { adminFileUrl, getAdminMarketItem, setMarketItemHidden, type AdminMarketItem, type BookCondition } from "@/lib/api";
import { CATEGORIES, gathered, labelOf, priceText, stateOf, typeOf, won } from "@/lib/market";
import { toast, toastError } from "@/lib/toast";
import { refreshPending } from "../../AdminNav";
import { Facts } from "../../members/[id]/Facts";
import { Deleted } from "../../members/Deleted";
import { fullTime } from "../../members/format";
import s from "../../members/members.module.css";
import { REASONS, ROOMS } from "../../reports/ReportDetail";
import { ReporterLink } from "../../reports/ReporterLink";
import { useFail, useLoad } from "../../useLoad";

// 지금은 물건 상태를 묻지 않고 GOOD으로 저장한다. 나머지는 예전에 책을 올릴 때 고른 값이다
const CONDITIONS: Record<BookCondition, string> = { LIKE_NEW: "쓰던 물건 · 새 책 같아요", GOOD: "쓰던 물건", USED: "쓰던 물건 · 필기가 있어요" };

/** 그 종류에 있는 값만 보인다. 서버는 없는 종류에도 가격과 물건 상태를 채워 보낸다 */
function factsOf({ item, major }: AdminMarketItem): [string, string | number | null][] {
  const { type } = item, until = item.deadline ? fullTime(item.deadline) : null;
  return [
    ["종류", typeOf(type).label], ["상태", stateOf(item).label],
    ...(type === "USED_GOODS" ? [["분류", item.category && labelOf(CATEGORIES, item.category)], ["물건 상태", item.brandNew ? "새 제품" : CONDITIONS[item.condition]], ["과목", item.course], ["가격", priceText(item.price)], ["만날 곳", item.place]] as [string, string | null][] : []),
    ...(type === "GROUP_BUY" ? [["1명이 낼 돈", won(item.price)], ["모인 인원", gathered(item)], ["마감", until], ["나눌 곳", item.place]] as [string, string | null][] : []),
    ...(type === "MEAL" ? [["모인 인원", gathered(item)], ["만나는 때", until], ["장소", item.place]] as [string, string | null][] : []),
    ...(type === "ERRAND" ? [["사례금", won(item.price)], ["지원", `${item.participantCount}명`], ["언제까지", until], ["장소", item.place]] as [string, string | null][] : []),
    ["댓글", `${item.commentCount}개`], ["올린 때", fullTime(item.createdAt)], ["글쓴이 학과", major], ["학생에게 보이는 이름", item.author],
  ];
}

/** 장터 글 하나. 숨기면 처리 전인 신고도 함께 처리한다. */
export default function MarketItemPage() {
  const { id } = useParams<{ id: string }>();
  const { data, error, reload } = useLoad(useCallback(() => getAdminMarketItem(id), [id]));
  const [busy, setBusy] = useState(false);
  const fail = useFail();
  async function setHidden(hidden: boolean) {
    setBusy(true);
    try {
      await setMarketItemHidden(id, hidden);
      toast(hidden ? "숨겼어요" : "다시 보여요");
      refreshPending(); // 신고도 함께 처리했으니 건수를 맞춘다
    } catch (err) {
      const message = fail(err, "지금은 처리하지 못했어요. 잠시 뒤 다시 시도해 주세요.");
      if (message) toastError(message);
    }
    await reload();
    setBusy(false);
  }
  if (error) return <div role="alert"><p>{error}</p><Button component={Link} href="/admin/market" variant="default">장터 목록으로</Button></div>;
  if (!data) return <p role="status">불러오고 있어요</p>;
  const { post, content, images, participants, reports, rooms } = data, { item, hidden, deletedAt } = post;
  return (
    <>
      <Link href="/admin/market" className={s.back}>장터 목록으로</Link>
      <div className={s.head}>
        <h1>{item.title}</h1>{hidden ? <Badge color="crimson">숨긴 글</Badge> : null}{deletedAt ? <span><Deleted at={deletedAt} /></span> : null}
        {deletedAt ? null : <div className={s.acts}>{hidden ? <Button variant="default" disabled={busy} onClick={() => void setHidden(false)}>다시 보이기</Button> : <Button color="crimson" disabled={busy} onClick={() => void setHidden(true)}>숨기기</Button>}</div>}
      </div>
      <Paper withBorder component="section" className={s.panel}>
        <h2>글 내용</h2>
        <p className={s.answer}>{content}</p>
        {item.linkUrl ? <p><a href={item.linkUrl} target="_blank" rel="noopener noreferrer" className={s.back}>{item.linkUrl}</a></p> : null}
        <Attachments files={images} urlOf={(fileId) => adminFileUrl(images.find((it) => it.id === fileId)!.url)} />
      </Paper>
      <Paper withBorder component="section" className={s.panel}>
        <h2>글 정보</h2>
        <p><Link href={`/admin/members/${post.memberId}`} className={s.back}>글쓴이 {post.studentId} {post.name}</Link></p>
        <Facts items={factsOf(post)} />
      </Paper>
      {item.type === "USED_GOODS" ? null : <Paper withBorder component="section" className={s.panel}>
        <h2>{item.type === "ERRAND" ? "지원한 학생" : "참여한 학생"} {participants.length}명</h2>
        {participants.length ? <div className={s.scroll}>
          <Table className={s.table}>
            <Table.Thead><Table.Tr><Table.Th>학생</Table.Th><Table.Th>학과</Table.Th><Table.Th>{item.type === "ERRAND" ? "지원한 때" : "참여한 때"}</Table.Th></Table.Tr></Table.Thead>
            <Table.Tbody>{participants.map((p) => <Table.Tr key={p.memberId}><Table.Td><Link href={`/admin/members/${p.memberId}`}>{p.studentId} {p.name}</Link> {p.selected ? <Badge>맡은 학생</Badge> : null}</Table.Td><Table.Td>{p.major ?? "–"}</Table.Td><Table.Td>{fullTime(p.joinedAt)}</Table.Td></Table.Tr>)}</Table.Tbody>
          </Table>
        </div> : <p className={s.empty}>아직 아무도 신청하지 않았어요</p>}
      </Paper>}
      <Paper withBorder component="section" className={s.panel}>
        <h2>받은 신고 {reports.length}건</h2>
        {reports.length ? <ul className={s.list}>{reports.map((r, i) => (
          <li key={i}>
            <strong>{REASONS[r.reason]}</strong> {r.handledAt ? null : <Badge color="orange">처리 전</Badge>}
            {r.detail ? <p>{r.detail}</p> : null}
            <p className={s.meta}>신고한 학생 <ReporterLink reporter={r.reporter} /> · {fullTime(r.createdAt)}{r.handledAt ? ` · ${r.handledBy} 님이 ${fullTime(r.handledAt)}에 처리했어요` : ""}</p>
          </li>
        ))}</ul> : <p className={s.empty}>받은 신고가 없어요</p>}
      </Paper>
      <Paper withBorder component="section" className={s.panel}>
        <h2>이 글의 채팅방 {rooms.length}개</h2>
        {rooms.length ? <ul className={s.list}>{rooms.map((r) => (
          <li key={r.id}>
            <Link href={`/admin/chats/${r.id}`}>{r.members ?? "탈퇴한 학생"}{r.memberCount > 3 ? ` 외 ${r.memberCount - 3}명` : ""}</Link>
            <p className={s.meta}>{ROOMS[r.kind]} · {r.lastMessageAt ? `마지막 대화 ${fullTime(r.lastMessageAt)}` : "아직 대화하기 전이에요"}</p>
          </li>
        ))}</ul> : <p className={s.empty}>아직 열린 채팅방이 없어요</p>}
      </Paper>
    </>
  );
}
