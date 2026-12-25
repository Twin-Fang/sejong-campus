import type { Inquiry, InquiryStatus, InquiryType } from "./api";

export const TYPES: { value: InquiryType; label: string }[] = [{ value: "QUESTION", label: "문의" }, { value: "BUG", label: "오류 제보" }];
export const typeLabel = (type: InquiryType) => TYPES.find((it) => it.value === type)!.label;

const STATES: Record<InquiryStatus, string> = { OPEN: "보냈어요", IN_PROGRESS: "확인하고 있어요", DONE: "처리했어요" };
/** 학생이 보는 상태. 답변이 있으면 처리 상태와 상관없이 답변이 온 것이다 */
export const stateLabel = ({ answer, status }: Inquiry) => (answer ? "답변이 왔어요" : STATES[status]);
