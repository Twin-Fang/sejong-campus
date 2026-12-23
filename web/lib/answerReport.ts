import type { AnswerReportReason } from "./api";

/** AI 답변을 신고하는 이유. 학생 화면과 관리자 화면이 같이 쓴다. */
export const ANSWER_REASONS: Record<AnswerReportReason, string> = {
  WRONG: "내용이 틀려요", OUTDATED: "지난 정보예요", INAPPROPRIATE: "부적절한 말이 있어요", PRIVACY: "개인정보가 보여요", OTHER: "다른 이유예요",
};
