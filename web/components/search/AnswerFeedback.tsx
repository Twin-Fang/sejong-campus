"use client";

import { useRef, useState } from "react";
import { Chip } from "@/components/Chip";
import { Icon, playHit } from "@/components/Icon";
import { FEEDBACK_REASONS } from "@/lib/answerFeedback";
import { ApiError, cancelAnswerRating, rateAnswer, type AnswerFeedbackReason, type AnswerRating } from "@/lib/api";
import { toastError } from "@/lib/toast";
import { ReportAnswer } from "./ReportAnswer";
import s from "@/app/(app)/search/search.module.css";

type Feedback = { rating: AnswerRating | null; reason: AnswerFeedbackReason | null };

/** 답변 아래의 좋아요, 싫어요와 신고. 누르면 바로 바뀌고, 저장하지 못하면 마지막으로 저장한 상태로 되돌린다. */
export function AnswerFeedback({ historyId, initial, reported }: { historyId: string; initial: Feedback; reported: boolean }) {
  const [now, setNow] = useState(initial);
  const saved = useRef(initial), latest = useRef(initial);
  const queue = useRef(Promise.resolve());
  const why = useRef<HTMLDivElement>(null);

  function change(next: Feedback) {
    setNow(next);
    latest.current = next;
    // 싫어요와 이유를 이어서 눌러도 누른 순서대로 저장한다
    queue.current = queue.current.then(async () => {
      try {
        await (next.rating ? rateAnswer(historyId, next.rating, next.reason) : cancelAnswerRating(historyId));
        saved.current = next;
      } catch (err) {
        // 그사이 다시 눌렀으면 그 요청의 결과를 따른다
        if (latest.current === next) setNow(saved.current);
        toastError(err instanceof ApiError ? err.message : "지금은 평가를 저장하지 못했어요. 잠시 뒤 다시 시도해 주세요.");
      }
    });
  }
  function press(e: React.MouseEvent<HTMLButtonElement>, rating: AnswerRating) {
    playHit(e.currentTarget);
    change({ rating: now.rating === rating ? null : rating, reason: null });
    // 새로 나온 이유가 아래에 붙은 질문창에 가리지 않게 한다
    requestAnimationFrame(() => why.current?.scrollIntoView({ block: "nearest" }));
  }
  return (
    <>
      <div className={s.feedback}>
        <button type="button" className={`${s.rate} hit`} aria-pressed={now.rating === "LIKE"} aria-label="좋아요" onClick={(e) => press(e, "LIKE")}><Icon name="thumbUp" size={22} /></button>
        <button type="button" className={`${s.rate} hit`} aria-pressed={now.rating === "DISLIKE"} aria-label="싫어요" onClick={(e) => press(e, "DISLIKE")}><Icon name="thumbDown" size={22} /></button>
        <ReportAnswer historyId={historyId} reported={reported} />
      </div>
      {now.rating === "DISLIKE" ? (
        <div ref={why} className={s.why}>
          <p>어떤 점이 아쉬웠어요? 고르지 않아도 돼요.</p>
          <div role="group" aria-label="아쉬웠던 점">
            {(Object.keys(FEEDBACK_REASONS) as AnswerFeedbackReason[]).map((key) => (
              <Chip key={key} selected={now.reason === key} onClick={() => change({ rating: "DISLIKE", reason: now.reason === key ? null : key })}>{FEEDBACK_REASONS[key]}</Chip>
            ))}
          </div>
        </div>
      ) : null}
    </>
  );
}
