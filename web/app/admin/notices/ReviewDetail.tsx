"use client";

import { useState } from "react";
import { Button } from "@/components/Button";
import { CategoryIcon } from "@/components/CategoryIcon";
import { Dialog } from "@/components/Dialog";
import type { NoticeCorrection, NoticeReview, ReviewNotice } from "@/lib/api";
import { interestLabel } from "@/lib/interests";
import { formatTime } from "../settings/formatTime";
import { CorrectionForm } from "./CorrectionForm";
import { day, period, TypeLine } from "./labels";
import s from "./review.module.css";

export type ReviewActions = {
  busy: boolean;
  /** 저장에 성공하면 true. close가 true면 '수정함'으로 넘긴다 */
  correct: (noticeId: string, value: NoticeCorrection, close: boolean) => Promise<boolean>;
  setStatus: (status: "FIXED" | "DISMISSED") => void;
};

const SourceLink = ({ notice }: { notice: ReviewNotice }) => (
  <a className={s.link} href={notice.url} target="_blank" rel="noreferrer" aria-label={`${notice.source} 원문 새 탭에서 보기`}>원문 보기 ↗</a>
);
const Changed = ({ on, children }: { on: boolean; children: React.ReactNode }) => (on ? <mark>{children}</mark> : <>{children}</>);

function Compare({ review }: { review: NoticeReview }) {
  const notice = review.notices[0];
  const next = review.status === "OPEN" ? review.suggestion : null;
  const value = (v: NoticeCorrection, mark: boolean) =>
    review.type === "CATEGORY" ? (
      <><CategoryIcon code={v.category} /><Changed on={mark && v.category !== notice.category}>{interestLabel(v.category)}</Changed></>
    ) : (
      <>
        <Changed on={mark && v.applyStart !== notice.applyStart}>{v.applyStart ? day(v.applyStart) : "시작일 없음"}</Changed><br />
        ~ <Changed on={mark && v.applyEnd !== notice.applyEnd}>{v.applyEnd ? day(v.applyEnd) : "마감일 없음"}</Changed>
      </>
    );
  const what = review.type === "CATEGORY" ? "분야" : "신청 기간";
  return (
    <dl className={s.compare}>
      <div><dt>{next ? "저장된" : "지금"} {what}</dt><dd>{value(notice, false)}</dd></div>
      {next ? <div><dt>다르게 읽은 {what}</dt><dd>{value(next, true)}</dd></div> : null}
    </dl>
  );
}

export function ReviewDetail({ review, fixed, actions }: { review: NoticeReview; fixed: Set<string>; actions: ReviewActions }) {
  const [editing, setEditing] = useState<string | null>(null);
  const [asking, setAsking] = useState(false);
  const notice = review.notices[0];
  const open = review.status === "OPEN";
  const conflict = review.type === "SCHEDULE_CONFLICT";

  const form = (target: ReviewNotice) => (
    <CorrectionForm notice={target} busy={actions.busy} onClose={() => setEditing(null)}
      onSave={async (value) => { if (await actions.correct(target.id, value, !conflict)) setEditing(null); }} />
  );

  // 의심된 값만 바꾼다. 나머지는 지금 값을 그대로 보낸다
  function applySuggestion() {
    const next = review.suggestion!;
    const value = { category: notice.category, applyStart: notice.applyStart, applyEnd: notice.applyEnd };
    actions.correct(notice.id, review.type === "DATE" ? { ...value, applyStart: next.applyStart, applyEnd: next.applyEnd } : { ...value, category: next.category }, true);
  }

  return (
    <article>
      <TypeLine type={review.type} />
      <h2 className={s.heading}>{notice.title}</h2>
      {conflict ? (
        <>
          <p className={s.muted}>대학원처럼 일정이 원래 다를 수 있어요. 원문을 보고 고칠 곳만 고쳐 주세요.</p>
          <ul className={s.boards}>
            {review.notices.map((x) => (
              <li key={x.id}>
                <div className={s.board}>
                  <div>
                    <strong>{x.source}</strong>
                    <p>{period(x.applyStart, x.applyEnd)}</p>
                    <small>{interestLabel(x.category)} · {day(x.publishedAt)} 게시{fixed.has(x.id) ? " · 고쳤어요" : ""}</small>
                  </div>
                  <div className={s.meta}>
                    <SourceLink notice={x} />
                    {open && editing !== x.id ? <Button onClick={() => setEditing(x.id)}>직접 고치기</Button> : null}
                  </div>
                </div>
                {editing === x.id ? form(x) : null}
              </li>
            ))}
          </ul>
        </>
      ) : (
        <>
          <div className={s.meta}><span>{notice.source} · {day(notice.publishedAt)} 게시</span><SourceLink notice={notice} /></div>
          <Compare review={review} />
          {review.evidence && open ? <p className={s.evidence}><span>AI가 근거로 본 문장</span>{review.evidence}</p> : null}
        </>
      )}
      {!open && review.handledAt ? (
        <p className={s.done}>{review.handledBy} 님이 {formatTime(review.handledAt)}에 {review.status === "FIXED" ? "고쳤어요" : "문제없음으로 뒀어요"}</p>
      ) : null}
      {editing && !conflict ? form(notice) : null}
      {open && !editing ? (
        <div className={s.acts}>
          <Button onClick={() => setAsking(true)} disabled={actions.busy}>문제없음</Button>
          {conflict ? (
            <Button variant="main" className={s.primary} disabled={actions.busy || fixed.size === 0} onClick={() => actions.setStatus("FIXED")}>수정 완료하기</Button>
          ) : (
            <>
              <Button onClick={() => setEditing(notice.id)} disabled={actions.busy}>직접 고치기</Button>
              <Button variant="main" className={s.primary} disabled={actions.busy} onClick={applySuggestion}>다르게 읽은 값으로 고치기</Button>
            </>
          )}
        </div>
      ) : null}
      <Dialog open={asking} onClose={() => setAsking(false)} title="문제없음으로 둘까요?"
        actions={<><Button onClick={() => setAsking(false)}>닫기</Button><Button variant="danger" onClick={() => { setAsking(false); actions.setStatus("DISMISSED"); }}>문제없음으로 두기</Button></>}>
        비교한 값이 바뀌기 전까지 다시 알리지 않아요.
      </Dialog>
    </article>
  );
}
