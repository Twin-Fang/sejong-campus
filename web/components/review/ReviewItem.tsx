"use client";

import { useState } from "react";
import { Button } from "@/components/Button";
import { Dialog } from "@/components/Dialog";
import { Icon } from "@/components/Icon";
import { ApiError, deleteCourseReview, reportCourseReview, setCourseReviewLike, updateCourseReview, type CourseReview } from "@/lib/api";
import { detailLabels, examLabel, termLabel, workloadLabel } from "@/lib/courseReview";
import { toast, toastError } from "@/lib/toast";
import s from "./courseReview.module.css";
import r from "./review.module.css";
import { ReviewForm } from "./ReviewForm";
import { StarRow } from "./StarRow";

const REASONS = ["욕설이나 비하가 있어요", "수업과 상관없는 내용이에요", "광고예요", "개인정보가 있어요"];

/** 강의평 하나. 내 글이면 고치거나 지우고, 남의 글이면 좋아요를 누르거나 신고한다. */
export function ReviewItem({ review, showCourse, onChange }: { review: CourseReview; showCourse?: boolean; onChange: () => void }) {
  const [mode, setMode] = useState<"edit" | "delete" | "report" | null>(null);
  const [like, setLike] = useState({ on: review.liked, count: review.likeCount });
  const [busy, setBusy] = useState(false);

  async function run(work: () => Promise<unknown>, done: string) {
    setBusy(true);
    try {
      await work();
      setMode(null);
      if (done) toast(done);
      return true;
    } catch (err) {
      toastError(err instanceof ApiError ? err.message : "지금은 처리하지 못했어요. 잠시 뒤 다시 시도해 주세요.");
      return false;
    } finally {
      setBusy(false);
    }
  }
  const facts = [["과제", workloadLabel(review.workload)], ["시험", examLabel(review.exam)], ...detailLabels({ ...review, term: null })];
  if (mode === "edit") {
    return (
      <li>
        <div className={s.item}>
        <strong>{review.courseName}</strong>
        <ReviewForm courseNumber={review.courseNumber} first={review} submitLabel="고친 내용 저장하기" onCancel={() => setMode(null)}
          onSubmit={async (body) => { await updateCourseReview(review.id, body); toast("강의평을 고쳤어요"); setMode(null); onChange(); }} />
        </div>
      </li>
    );
  }
  return (
    <li>
      <div className={s.item}>
        {showCourse ? <div className={s.title}><strong>{review.courseName}</strong><span>{review.instructor} 교수님</span></div> : null}
        <StarRow value={review.rating} />
        {review.term ? <small>{termLabel(review.term)}</small> : null}
        <p>{review.content}</p>
        <p className={s.facts}>{facts.map(([name, label]) => `${name} ${label}`).join(" · ")}</p>
        {review.hidden ? <p className={s.hidden}>신고로 숨겨진 글이에요. 다른 학생에게는 보이지 않아요.</p> : null}
      </div>
      <div className={s.acts}>
        {review.mine ? <>
          {like.count ? <span aria-label={`좋아요 ${like.count}개`}><span><Icon name="heart" size={13} />{like.count}</span></span> : null}
          <button type="button" onClick={() => setMode("edit")}><span>고치기</span></button><button type="button" onClick={() => setMode("delete")}><span>지우기</span></button>
        </> : <>
          <button type="button" aria-pressed={like.on} disabled={busy} onClick={async () => {
            const on = !like.on;
            if (await run(() => setCourseReviewLike(review.id, on), "")) setLike({ on, count: like.count + (on ? 1 : -1) });
          }}><span><Icon name="heart" size={13} />좋아요{like.count ? ` ${like.count}` : ""}</span></button>
          <button type="button" aria-label="신고하기" onClick={() => setMode("report")}><span>신고</span></button>
        </>}
      </div>
      <Dialog open={mode === "delete"} onClose={() => setMode(null)} title="강의평을 지울까요?" actions={<>
        <Button onClick={() => setMode(null)}>닫기</Button>
        <Button variant="danger" disabled={busy} onClick={async () => { if (await run(() => deleteCourseReview(review.id), "강의평을 지웠어요")) onChange(); }}>지우기</Button>
      </>}>지우면 되돌릴 수 없어요. 이 강의평으로 받은 크레딧이 있으면 함께 회수해요.</Dialog>
      <Dialog open={mode === "report"} onClose={() => setMode(null)} title="왜 신고해요?" actions={<Button onClick={() => setMode(null)}>닫기</Button>}>
        <span className={r.reasons}>{REASONS.map((reason) => <Button key={reason} disabled={busy} onClick={() => void run(() => reportCourseReview(review.id, reason), "신고했어요. 확인할게요.")}>{reason}</Button>)}</span>
      </Dialog>
    </li>
  );
}
