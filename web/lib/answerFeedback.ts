import type { AnswerFeedbackReason } from "./api";

/** AI 답변에 싫어요를 누른 이유. */
export const FEEDBACK_REASONS: Record<AnswerFeedbackReason, string> = {
  WRONG: "틀렸어요", INCOMPLETE: "부족해요", OUTDATED: "오래됐어요", OTHER: "다른 이유예요",
};
