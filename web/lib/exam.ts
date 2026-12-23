import type { ExamKind } from "./api";

export const KINDS: [ExamKind, string][] = [["ORIGINAL", "기출 원본"], ["RESTORED", "기출 복원"], ["SUMMARY", "정리본"]];
export const kindLabel = (kind: ExamKind) => KINDS.find(([key]) => key === kind)![1];
