import type { ExamKind, ExamRefundReason, ExamRefundStatus } from "./api";

export const KINDS: [ExamKind, string][] = [["ORIGINAL", "기출 원본"], ["RESTORED", "기출 복원"], ["SUMMARY", "정리본"]];
export const kindLabel = (kind: ExamKind) => KINDS.find(([key]) => key === kind)![1];

export const REFUND_REASONS: [ExamRefundReason, string][] = [["BROKEN_FILE", "파일이 열리지 않아요"], ["DIFFERENT", "설명과 달라요"], ["POOR", "내용이 부실해요"], ["OTHER", "다른 이유예요"]];
export const REFUND_STATUS: Record<ExamRefundStatus, string> = { REQUESTED: "환불 요청을 확인하고 있어요", APPROVED: "환불했어요", REJECTED: "환불하지 않았어요" };
