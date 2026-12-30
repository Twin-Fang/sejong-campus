import { useCallback, useState } from "react";
import { Chip } from "@/components/Chip";
import { Attachments } from "@/components/community/Attachments";
import { adminFileUrl, getMemberActivities, type MemberActivityKind } from "@/lib/api";
import { useAdmin } from "../adminMe";
import { AdminLink as Link } from "../AdminLink";
import { Deleted } from "./Deleted";
import { fullTime } from "./format";
import s from "./members.module.css";
import { PagedList } from "./PagedList";

const KINDS: [MemberActivityKind | null, string][] = [
  [null, "전체"], ["COMMUNITY", "글과 댓글"], ["LIKE", "좋아요"], ["MARKET", "장터"], ["GATHER", "같이 하기"], ["CHAT", "채팅"], ["REVIEW", "강의평"], ["EXAM", "족보"],
  ["CLUB", "동아리"], ["SAVE", "저장"], ["REPORT", "신고와 차단"], ["CREDIT", "크레딧"], ["PAYMENT", "결제"], ["QUESTION", "AI 질문"],
];

/** 학생이 한 일을 최근 것부터 보인다. memberId가 없으면 모든 학생의 것이고 누가 했는지도 보인다. */
export function ActivityList({ memberId }: { memberId?: string }) {
  const { can } = useAdmin();
  const kinds = KINDS.filter(([key]) => key === "CHAT" ? can("CHAT_VIEW") : key === "REPORT" ? can("CHAT_VIEW") && can("QUESTION_VIEW") : key === "CREDIT" ? can("CREDIT_VIEW") : key === "PAYMENT" ? can("PAYMENT_VIEW") : key === "QUESTION" ? can("QUESTION_VIEW") : true);
  const [kind, setKind] = useState<MemberActivityKind | null>(null), [deletedOnly, setDeletedOnly] = useState(false);
  const load = useCallback((page: number) => getMemberActivities(kind, deletedOnly, page, memberId), [kind, deletedOnly, memberId]);
  return (
    <>
      <div className={s.chips} role="group" aria-label="활동 종류">
        {kinds.map(([key, label]) => <Chip key={label} selected={kind === key} onClick={() => setKind(key)}>{label}</Chip>)}
      </div>
      <div className={s.chips}><Chip selected={deletedOnly} onClick={() => setDeletedOnly(!deletedOnly)}>학생이 지운 것만</Chip></div>
      {/* 찾는 조건이 바뀌면 새로 만들어 첫 쪽부터 보인다 */}
      <PagedList key={`${kind} ${deletedOnly}`} load={load} unit="건" empty={deletedOnly ? "학생이 글을 지우면 여기에 보여요" : "활동하면 여기에 보여요"}>
        {(rows) => (
          <ul className={s.list}>
            {rows.map((x, i) => (
              <li key={i}>
                <p className={s.meta}>{fullTime(x.at)}{memberId ? null : <> · <Link href={`/admin/members/${x.memberId}`}>{x.studentId} {x.name}</Link></>} · {x.action}</p>
                <strong>{x.roomId ? <Link href={`/admin/chats/${x.roomId}`}>{x.title}</Link> : (x.kind === "MARKET" || x.kind === "GATHER") && x.targetId ? <Link href={`/admin/${x.kind === "MARKET" ? "market" : "gather"}/${x.targetId}`}>{x.title}</Link> : x.title}</strong>
                {x.content ? <p className={s.answer}>{x.content}</p> : null}
                <Attachments files={x.files} urlOf={(fileId) => adminFileUrl(x.files.find((it) => it.id === fileId)!.url)} />
                {x.deletedAt ? <p className={s.meta}><Deleted at={x.deletedAt} /></p> : null}
                {x.detail ? <p className={s.meta}>{x.detail}</p> : null}
              </li>
            ))}
          </ul>
        )}
      </PagedList>
    </>
  );
}
