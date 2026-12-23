"use client";

import { useState } from "react";
import { Button } from "@/components/Button";
import { Chip } from "@/components/Chip";
import { Dialog } from "@/components/Dialog";
import { Icon } from "@/components/Icon";
import { handleReport, restrictAuthor, type ReportedContent } from "@/lib/api";
import s from "../../notices/review.module.css";
import { formatTime } from "../../settings/formatTime";
import c from "../community.module.css";

const REASONS: Record<ReportedContent["reports"][number]["reason"], string> = {
  ABUSE: "욕설이나 비방", SEXUAL: "음란한 내용", SPAM: "광고나 도배", PRIVACY: "개인정보 노출", OTHER: "다른 이유",
};
const DISPLAYS: Record<ReportedContent["author"]["display"], string> = { ANONYMOUS: "익명으로 썼어요", PARTIAL: "이름을 가리고 썼어요", FULL: "이름을 공개하고 썼어요" };
const DAYS = [1, 3, 7, 30];

export const TargetLine = ({ report }: { report: ReportedContent }) => (
  <span className={s.type}><Icon name={report.target === "POST" ? "list" : "chat"} size={20} />{report.boardName} · {report.target === "POST" ? "글" : "댓글"}</span>
);

export function ReportDetail({ report, open, busy, run }: { report: ReportedContent; open: boolean; busy: boolean; run: (work: () => Promise<unknown>, done: string) => Promise<void> }) {
  const [restricting, setRestricting] = useState(false);
  const [days, setDays] = useState(7);
  const { author } = report;
  const hide = <Button variant="main" className={s.primary} disabled={busy} onClick={() => void run(() => handleReport(report, "HIDE"), "숨겼어요")}>숨기기</Button>;
  return (
    <article>
      <TargetLine report={report} />
      <h2 className={s.heading}>{report.title}</h2>
      <div className={s.meta}>{report.target === "POST" ? null : <span>이 글에 단 댓글이에요 ·</span>}<span>{formatTime(report.createdAt)}</span></div>
      <p className={c.content}>{report.content}</p>
      <dl className={c.info}>
        <div>
          <dt>작성자</dt>
          <dd>{author.studentId} {author.name}<small>{author.major ? `${author.major} · ` : ""}{DISPLAYS[author.display]}</small></dd>
        </div>
        <div>
          <dt>이용 제한</dt>
          <dd>{author.restrictedUntil ? `${formatTime(author.restrictedUntil)}까지 글과 댓글을 쓸 수 없어요` : "지금은 없어요"}
            {author.pastRestrictions ? <small>전에 {author.pastRestrictions}번 받았어요</small> : null}</dd>
        </div>
        <div>
          <dt>신고 {report.reports.length}건</dt>
          <dd><ul>{report.reports.map((r, i) => <li key={i}>{REASONS[r.reason]}<small>{r.detail ? `${r.detail} · ` : ""}{formatTime(r.createdAt)}</small></li>)}</ul></dd>
        </div>
      </dl>
      {!open && report.handledAt ? <p className={s.done}>{report.handledBy} 님이 {formatTime(report.handledAt)}에 처리했어요. 지금은 학생에게 {report.hidden ? "보이지 않아요." : "보여요."}</p> : null}
      <div className={s.acts}>
        {open ? <Button disabled={busy} onClick={() => void run(() => handleReport(report, "DISMISS"), "문제없음으로 뒀어요")}>문제없음</Button> : null}
        <Button disabled={busy} onClick={() => setRestricting(true)}>{author.restrictedUntil ? "제한 기한 바꾸기" : "이용 제한하기"}</Button>
        {report.hidden ? <Button disabled={busy} onClick={() => void run(() => handleReport(report, "RESTORE"), "다시 보여요")}>다시 보이기</Button> : hide}
      </div>
      <Dialog open={restricting} onClose={() => setRestricting(false)} title="언제까지 막을까요?"
        actions={<><Button onClick={() => setRestricting(false)}>닫기</Button><Button variant="danger" onClick={() => { setRestricting(false); void run(() => restrictAuthor(report, days), `${days}일 동안 막았어요`); }}>{days}일 동안 막기</Button></>}>
        글과 댓글을 쓰거나 고칠 수 없어요. 다시 가입해도 이어져요.
        <span className={c.days}>{DAYS.map((d) => <Chip key={d} selected={days === d} onClick={() => setDays(d)}>{d}일</Chip>)}</span>
      </Dialog>
    </article>
  );
}
