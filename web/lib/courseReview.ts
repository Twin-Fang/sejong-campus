import type { ExamStyle, Workload } from "./api";

export const WORKLOADS: [Workload, string][] = [["LOW", "적어요"], ["MEDIUM", "보통이에요"], ["HIGH", "많아요"]];
export const EXAMS: [ExamStyle, string][] = [["NONE", "없어요"], ["ONCE", "한 번"], ["TWICE", "두 번"], ["MORE", "세 번 이상"]];
export const workloadLabel = (value: Workload) => WORKLOADS.find(([key]) => key === value)![1];
export const examLabel = (value: ExamStyle) => EXAMS.find(([key]) => key === value)![1];
export const coursePath = (courseNumber: string, instructor: string) => `/reviews/${encodeURIComponent(courseNumber)}/${encodeURIComponent(instructor)}`;
