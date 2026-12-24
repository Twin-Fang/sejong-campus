"use client";

import Link from "next/link";
import { useState } from "react";
import { Attachments } from "@/components/community/Attachments";
import { Button } from "@/components/Button";
import { Chip } from "@/components/Chip";
import { Dialog } from "@/components/Dialog";
import { Icon } from "@/components/Icon";
import { handleReport, reportedFileUrl, suspendMember, type ReportedContent } from "@/lib/api";
import s from "../notices/review.module.css";
import { formatTime } from "../settings/formatTime";
import { fullTime } from "../members/format";
import c from "../community/community.module.css";

export const REASONS: Record<ReportedContent["reports"][number]["reason"], string> = {
  ABUSE: "욕설이나 비방", SEXUAL: "음란한 내용", SPAM: "광고나 도배", PRIVACY: "개인정보 노출", PROHIBITED_TRADE: "금지된 거래", OTHER: "다른 이유",
};
export const DISPLAYS: Record<ReportedContent["author"]["display"], string> = { ANONYMOUS: "익명으로 썼어요", PARTIAL: "이름을 가리고 썼어요", FULL: "이름을 공개하고 썼어요" };
const DAYS = [{ value: 1, label: "1일" }, { value: 7, label: "7일" }, { value: 30, label: "30일" }, { value: null, label: "영구" }];

export const TargetLine = ({ report }: { report: ReportedContent }) => (
  <span className={s.type}><Icon name={report.target === "POST" ? "list" : "chat"} size={20} />{report.boardName} · {report.target === "POST" ? "글" : "댓글"}</span>
);

export function ReportDetail({ report, open, busy, run }: { report: ReportedContent; open: boolean; busy: boolean; run: (work: () => Promise<unknown>, done: string) => Promise<void> }) {
  const [restricting, setRestricting] = useState(false);
  const [days, setDays] = useState<number | null>(7);
  const { author } = report;
  const hide = <Button variant="main" className={s.primary} disabled={busy} onClick={() => void run(() => handleReport(report, "HIDE"), "숨겼어요")}>숨기기</Button>;
  return (
    <article>
      <TargetLine report={report} />
      <h2 className={s.heading}>{report.title}</h2>
      <div className={s.meta}>{report.target === "POST" ? null : <span>이 글에 단 댓글이에요 ·</span>}<span>{formatTime(report.createdAt)}</span></div>
      <p className={c.content}>{report.content}</p>
      <Attachments files={report.files} urlOf={(fileId) => reportedFileUrl(report.id, fileId)} />
      <dl className={c.info}>
        <div>
          <dt>작성자</dt>
          <dd><Link href={`/admin/members/${author.memberId}`}>{author.studentId} {author.name}</Link><small>{author.major ? `${author.major} · ` : ""}{DISPLAYS[author.display]}</small></dd>
        </div>
        <div>
          <dt>이용 제한</dt>
          <dd>{author.suspended ? `${author.suspendedUntil ? `${fullTime(author.suspendedUntil)}까지` : "기한 없이"} 글과 댓글을 쓸 수 없어요` : "지금은 없어요"}
            {author.pastSuspensions ? <small>전에 {author.pastSuspensions}번 받았어요</small> : null}</dd>
        </div>
        <div>
          <dt>신고 {report.reports.length}건</dt>
          <dd><ul>{report.reports.map((r, i) => <li key={i}>{REASONS[r.reason]}<small>{r.detail ? `${r.detail} · ` : ""}{formatTime(r.createdAt)}</small></li>)}</ul></dd>
        </div>
      </dl>
      {!open && report.handledAt ? <p className={s.done}>{report.handledBy} 님이 {formatTime(report.handledAt)}에 처리했어요. 지금은 학생에게 {report.hidden ? "보이지 않아요." : "보여요."}</p> : null}
      <div className={s.acts}>
        {open ? <Button disabled={busy} onClick={() => void run(() => handleReport(report, "DISMISS"), "문제없음으로 뒀어요")}>문제없음</Button> : null}
        <Button disabled={busy} onClick={() => setRestricting(true)}>{author.suspended ? "제한 기한 바꾸기" : "이용 제한하기"}</Button>
        {report.hidden ? <Button disabled={busy} onClick={() => void run(() => handleReport(report, "RESTORE"), "다시 보여요")}>다시 보이기</Button> : hide}
      </div>
      <Dialog open={restricting} onClose={() => setRestricting(false)} title="언제까지 막을까요?"
        actions={<><Button onClick={() => setRestricting(false)}>닫기</Button><Button variant="danger" onClick={() => { setRestricting(false); void run(() => suspendMember(author.memberId, { scope: "COMMUNITY", days, reason: `신고된 ${report.target === "POST" ? "글" : "댓글"}: ${REASONS[report.reports[0].reason]}` }), "막았어요"); }}>{days ? `${days}일 동안` : "계속"} 막기</Button></>}>
        글과 댓글을 쓰거나 고칠 수 없어요. 다시 가입해도 이어지고, 회원 화면에서 풀 수 있어요.
        <span className={c.days}>{DAYS.map((d) => <Chip key={d.label} selected={days === d.value} onClick={() => setDays(d.value)}>{d.label}</Chip>)}</span>
      </Dialog>
    </article>
  );
}
