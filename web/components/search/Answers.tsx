"use client";

import { useEffect, useRef, useState } from "react";
import { Button } from "@/components/Button";
import { ApiError, chooseAnswer, type AnswerFeedbackReason, type AnswerRating, type AnswerVersion, type SearchResponse } from "@/lib/api";
import { toastError } from "@/lib/toast";
import { Answer } from "./Answer";
import { AnswerFeedback } from "./AnswerFeedback";
import s from "@/app/(app)/search/search.module.css";

type Props = {
  turnId: number; response: SearchResponse; historyId?: string | null; saved: ReadonlySet<string>;
  rating?: AnswerRating | null; feedbackReason?: AnswerFeedbackReason | null; reported?: boolean;
};

// 어느 쪽이 새 지침의 답인지 자리로 알 수 없게 섞는다. 무작위로 만든 id로 정해서 다시 그려도 자리가 그대로다
const isSwapped = (historyId: string) => parseInt(historyId.slice(-1), 16) % 2 === 1;

/** 질문 하나의 답변과 평가. 서버가 답변을 두 개 주면 하나를 고를 때까지 둘 다 보여 준다. */
export function Answers({ turnId, response, historyId, saved, rating = null, feedbackReason = null, reported = false }: Props) {
  const [chosen, setChosen] = useState<AnswerVersion | null>(null);
  const [busy, setBusy] = useState(false);
  const box = useRef<HTMLDivElement>(null);

  // 고른 버튼이 사라지므로 초점은 남은 답변으로, 화면은 질문부터 보이게 옮긴다
  useEffect(() => {
    if (!chosen) return;
    box.current?.focus({ preventScroll: true });
    box.current?.closest("[data-turn]")?.scrollIntoView({ block: "start" });
  }, [chosen]);

  async function choose(id: string, version: AnswerVersion) {
    setBusy(true);
    try {
      await chooseAnswer(id, version);
      setChosen(version);
    } catch (err) {
      toastError(err instanceof ApiError ? err.message : "지금은 고른 답변을 저장하지 못했어요. 잠시 뒤 다시 시도해 주세요.");
    } finally {
      setBusy(false);
    }
  }

  const answers: { version: AnswerVersion; answer: SearchResponse }[] = [{ version: "CURRENT", answer: response }];
  if (historyId && response.alternative) {
    answers.push({ version: "CANDIDATE", answer: response.alternative });
    if (isSwapped(historyId)) answers.reverse();
  }
  const shown = chosen ? answers.filter((a) => a.version === chosen) : answers;
  const comparing = shown.length > 1;
  return (
    <div ref={box} tabIndex={-1} className={s.answers}>
      {comparing ? <h2 className={s.ask}>어느 답변이 더 좋아요?</h2> : null}
      <div className={comparing ? s.pair : undefined}>
        {shown.map(({ version, answer }, i) => (
          <section key={version} aria-label={comparing ? `답변 ${i + 1}` : undefined}>
            {comparing ? <h3 className={s.name}>답변 {i + 1}</h3> : null}
            <Answer rowKey={`${turnId}-${i + 1}`} response={answer} saved={saved} />
            {comparing && historyId ? <div className={s.pick}><Button disabled={busy} onClick={() => void choose(historyId, version)}>답변 {i + 1} 고르기</Button></div> : null}
          </section>
        ))}
      </div>
      {historyId && !comparing && response.status !== "LIST_ONLY" ? <AnswerFeedback historyId={historyId} initial={{ rating, reason: feedbackReason }} reported={reported} /> : null}
    </div>
  );
}
