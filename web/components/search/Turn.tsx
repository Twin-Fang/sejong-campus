"use client";

import { Button } from "@/components/Button";
import type { AnswerFeedbackReason, AnswerRating, SearchResponse } from "@/lib/api";
import { Answers } from "./Answers";
import s from "@/app/(app)/search/search.module.css";

/** askedAt은 서버에서 불러온 지난 질문에만 있다. historyId가 없으면 평가하거나 신고할 답변이 없다. */
export type TurnData = { id: number; question: string; askedAt?: string } & (
  | { state: "loading" }
  | { state: "done"; response: SearchResponse; historyId?: string | null; rating?: AnswerRating | null; feedbackReason?: AnswerFeedbackReason | null; reported?: boolean }
  | { state: "error"; message: string; canRetry: boolean }
);

const ASKED = new Intl.DateTimeFormat("ko-KR", { month: "long", day: "numeric", hour: "numeric", minute: "2-digit", timeZone: "Asia/Seoul" });

/** 묻고 답하기 한 번. 내가 물은 말은 오른쪽 말풍선, 답은 그 아래 왼쪽에 풀어서 그린다. */
export function Turn({ turn, saved, onRetry }: { turn: TurnData; saved: ReadonlySet<string>; onRetry: () => void }) {
  function body() {
    if (turn.state === "loading") return <p className={s.wait} role="status"><i /><i /><i />찾고 있어요</p>;
    if (turn.state === "error") {
      return <><p className={s.msg} role="alert">{turn.message}</p>{turn.canRetry ? <Button className={s.retry} onClick={onRetry}>다시 시도하기</Button> : null}</>;
    }
    return <Answers turnId={turn.id} response={turn.response} historyId={turn.historyId} rating={turn.rating} feedbackReason={turn.feedbackReason} reported={turn.reported} saved={saved} />;
  }
  return (
    <article className={s.turn} data-turn="">
      {turn.askedAt ? <time className={s.asked} dateTime={turn.askedAt}>{ASKED.format(new Date(turn.askedAt))}</time> : null}
      <p className={s.me}>{turn.question}</p>
      <div>{body()}</div>
    </article>
  );
}
