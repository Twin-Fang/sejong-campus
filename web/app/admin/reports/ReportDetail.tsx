"use client";

import { useState } from "react";
import { Attachments } from "@/components/community/Attachments";
import { Button } from "@/components/Button";
import { Chip } from "@/components/Chip";
import { Dialog } from "@/components/Dialog";
import { Sent } from "@/components/emoticon/Sent";
import { Icon } from "@/components/Icon";
import { deleteReportedFeed, handleReport, isFeedTarget, reportedFileUrl, suspendMember, type ChatRoomKind, type ReportedContent, type ReportedMessage } from "@/lib/api";
import { AdminLink as Link } from "../AdminLink";
import s from "../notices/review.module.css";
import { formatTime } from "../settings/formatTime";
import { Deleted } from "../members/Deleted";
import { fullTime } from "../members/format";
import { Shared } from "../chats/Shared";
import c from "../community/community.module.css";
import { NearbyMessages } from "./NearbyMessages";
import { ReporterLink } from "./ReporterLink";
import { Stickers } from "./Stickers";

export const REASONS: Record<ReportedContent["reports"][number]["reason"], string> = {
  ABUSE: "욕설이나 비방", SEXUAL: "음란한 내용", SPAM: "광고나 도배", PRIVACY: "개인정보 노출", PROHIBITED_TRADE: "금지된 거래", OTHER: "다른 이유",
};
export const DISPLAYS: Record<NonNullable<ReportedContent["author"]>["display"], string> = { ANONYMOUS: "익명으로 썼어요", PARTIAL: "이름을 가리고 썼어요", FULL: "이름을 공개하고 썼어요" };
const DAYS = [{ value: 1, label: "1일" }, { value: 7, label: "7일" }, { value: 30, label: "30일" }, { value: null, label: "영구" }];

const TARGETS = { POST: "글", COMMENT: "댓글", MESSAGE: "메시지", FEED_POST: "글", FEED_COMMENT: "댓글", STORY: "사진", STORY_ANSWER: "질문의 답" };
export const ROOMS: Record<ChatRoomKind, string> = { MARKET_DIRECT: "장터 1:1 채팅", MARKET_GROUP: "장터 단체 채팅", CLUB_GROUP: "동아리 채팅", CLUB_LEADER_GROUP: "동아리 회장단 채팅", FRIEND_DIRECT: "친구 1:1 채팅", COURSE_GROUP: "과목 채팅", TEAM_GROUP: "팀 채팅", GATHER_GROUP: "같이 하기 단체 채팅", SUPPORT_GROUP: "세종캠퍼스 메시지" };
/** 방이 장터 글에 딸렸는지. 아니면 targetId가 글이 아니다 */
export const isMarketRoom = (kind: ChatRoomKind) => kind === "MARKET_DIRECT" || kind === "MARKET_GROUP";

export const TargetLine = ({ report }: { report: ReportedContent | ReportedMessage }) => (
  <span className={s.type}><Icon name={report.target === "POST" ? "list" : "chat"} size={20} />{report.target === "MESSAGE" ? ROOMS[report.kind] : report.boardName} · {TARGETS[report.target]}</span>
);

export function ReportDetail({ report, open, busy, run }: { report: ReportedContent | ReportedMessage; open: boolean; busy: boolean; run: (work: () => Promise<unknown>, done: string) => Promise<void> }) {
  const [restricting, setRestricting] = useState(false);
  const [deleting, setDeleting] = useState(false);
  const [days, setDays] = useState<number | null>(7);
  const { author } = report, account = report.target === "MESSAGE" ? null : report.account, marketPostId = report.target !== "MESSAGE" ? report.marketPostId : isMarketRoom(report.kind) ? report.targetId : null;
  const gatherPostId = report.target !== "MESSAGE" ? report.gatherPostId : report.kind === "GATHER_GROUP" ? report.targetId : null, postHref = marketPostId ? `/admin/market/${marketPostId}` : gatherPostId ? `/admin/gather/${gatherPostId}` : null;
  const deletedAt = report.target === "MESSAGE" ? null : report.deletedAt;
  const hide = <Button variant="main" className={s.primary} disabled={busy} onClick={() => void run(() => handleReport(report, "HIDE"), "숨겼어요")}>숨기기</Button>;
  return (
    <article>
      <TargetLine report={report} />
      <h2 className={s.heading}>{postHref ? <Link href={postHref}>{report.title}</Link> : report.title}</h2>
      <div className={s.meta}>{report.target === "POST" || report.target === "FEED_POST" || report.target === "STORY" ? null : <span>{report.target === "STORY_ANSWER" ? "이 질문에 쓴 답이에요" : report.target !== "MESSAGE" ? "이 글에 단 댓글이에요" : postHref ? "이 글에서 이어진 대화예요" : "이 방에서 나눈 대화예요"} ·</span>}<span>{formatTime(report.createdAt)}</span>{deletedAt ? <span>· <Deleted at={deletedAt} /></span> : null}</div>
      {report.target === "MESSAGE" && report.shared ? <Shared shared={report.shared} /> : report.target === "MESSAGE" && report.emoticon ? <Sent emoticon={report.emoticon} home="/admin/emoticons" /> : report.content ? <p className={c.content}>{report.content}</p> : null}
      <Attachments files={report.files} urlOf={(fileId) => reportedFileUrl(report, fileId)} />
      {report.target === "MESSAGE" ? <><NearbyMessages report={report} /><p className={c.meta}><Link href={`/admin/chats/${report.roomId}`}>전체 대화 보기</Link></p></> : null}
      {report.target === "STORY" && report.stickers?.length ? <Stickers stickers={report.stickers} busy={busy} run={run} /> : null}
      <dl className={c.info}>
        {account ? <div><dt>공식 계정</dt><dd><Link href={`/admin/accounts/${account.id}`}>{account.name}</Link></dd></div> : null}
        <div>
          <dt>{report.target === "MESSAGE" ? "보낸 학생" : account ? "실제로 올린 학생" : "작성자"}</dt>
          <dd>{author ? <><Link href={`/admin/members/${author.memberId}`}>{author.studentId} {author.name}</Link><small>{author.major ? `${author.major} · ` : ""}{account ? "단체 이름으로 올렸어요" : DISPLAYS[author.display]}</small></> : "탈퇴한 학생"}</dd>
        </div>
        {author ? <div>
          <dt>이용 제한</dt>
          <dd>{author.suspended ? `${author.suspendedUntil ? `${fullTime(author.suspendedUntil)}까지` : "기한 없이"} 글, 댓글, 채팅을 쓸 수 없어요` : "지금은 없어요"}
            {author.pastSuspensions ? <small>전에 {author.pastSuspensions}번 받았어요</small> : null}</dd>
        </div> : null}
        <div>
          <dt>신고 {report.reports.length}건</dt>
          <dd><ul>{report.reports.map((r, i) => <li key={i}>{REASONS[r.reason]}<small>신고한 학생 <ReporterLink reporter={r.reporter} /></small><small>{r.detail ? `${r.detail} · ` : ""}{formatTime(r.createdAt)}</small></li>)}</ul></dd>
        </div>
      </dl>
      {!open && report.handledAt ? <p className={s.done}>{report.handledBy} 님이 {formatTime(report.handledAt)}에 처리했어요. 지금은 학생에게 {report.hidden || deletedAt ? "보이지 않아요." : "보여요."}</p> : null}
      <div className={s.acts}>
        {open ? <Button disabled={busy} onClick={() => void run(() => handleReport(report, "DISMISS"), deletedAt ? "신고를 확인했어요" : "문제없음으로 뒀어요")}>{deletedAt ? "신고 확인하기" : "문제없음"}</Button> : null}
        {author ? <Button disabled={busy} onClick={() => setRestricting(true)}>{author.suspended ? "제한 기한 바꾸기" : "이용 제한하기"}</Button> : null}
        {deletedAt ? null : report.hidden ? <Button disabled={busy} onClick={() => void run(() => handleReport(report, "RESTORE"), "다시 보여요")}>다시 보이기</Button> : hide}
        {report.target !== "MESSAGE" && isFeedTarget(report.target) && (!deletedAt || report.files.length) ? <Button disabled={busy} onClick={() => setDeleting(true)}>지우기</Button> : null}
      </div>
      {report.target !== "MESSAGE" ? <Dialog open={deleting} onClose={() => setDeleting(false)} title="완전히 지울까요?"
        actions={<><Button onClick={() => setDeleting(false)}>닫기</Button><Button variant="danger" onClick={() => { setDeleting(false); void run(() => deleteReportedFeed(report), "지웠어요"); }}>지우기</Button></>}>
        {report.target === "STORY_ANSWER" ? "되돌릴 수 없어요." : "사진도 함께 지우고 되돌릴 수 없어요."} 잠시 가리려면 숨기기를 쓰세요.
      </Dialog> : null}
      {author ? <Dialog open={restricting} onClose={() => setRestricting(false)} title="언제까지 막을까요?"
        actions={<><Button onClick={() => setRestricting(false)}>닫기</Button><Button variant="danger" onClick={() => { setRestricting(false); void run(() => suspendMember(author.memberId, { scope: "COMMUNITY", days, reason: `신고된 ${TARGETS[report.target]}: ${REASONS[report.reports[0].reason]}` }), "막았어요"); }}>{days ? `${days}일 동안` : "계속"} 막기</Button></>}>
        글과 댓글을 쓰거나 고칠 수 없고, 채팅도 보낼 수 없어요. 다시 가입해도 이어지고, 회원 화면에서 풀 수 있어요.
        <span className={c.days}>{DAYS.map((d) => <Chip key={d.label} selected={days === d.value} onClick={() => setDays(d.value)}>{d.label}</Chip>)}</span>
      </Dialog> : null}
    </article>
  );
}
