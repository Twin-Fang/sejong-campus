import type { EvaluationCourse } from "./api";

/** 의견 앞에 늘 넣는 문구. 이 기기에만 저장한다. */
export type OpinionPrefix = { good: string; improve: string };

const PREFIX_KEY = "sc_opinion_prefix";
export const OPINION_MIN = 20;

export function loadPrefix(): OpinionPrefix {
  try { return { good: "", improve: "", ...JSON.parse(localStorage.getItem(PREFIX_KEY) ?? "{}") }; } catch { return { good: "", improve: "" }; }
}
export const savePrefix = (prefix: OpinionPrefix) => localStorage.setItem(PREFIX_KEY, JSON.stringify(prefix));
export const withPrefix = (prefix: string, text: string) => [prefix.trim(), text.trim()].filter(Boolean).join(" ");

/** 학교는 빈칸, .., !!를 빼고 글자를 센다. */
export const opinionLength = (text: string) => text.replace(/!!|\.\.|\s/g, "").length;

export const courseKey = (course: Pick<EvaluationCourse, "courseNumber" | "section">) => `${course.courseNumber}-${course.section}`;
export const leftSurveys = (course: EvaluationCourse) => course.surveys.filter((it) => !it.done).length;
export const hasLeft = (course: EvaluationCourse) => leftSurveys(course) > 0 || course.opinion === "LEFT";

/** 학생이 확인한 과목 하나의 답. answers는 교수마다 문항 번호로 고른 값이다. */
export type EvaluationInput = {
  surveys: { instructor: string; answers: Record<number, string>; written: string[] }[];
  opinion: { good: string; improve: string; extra: string; secret: boolean; anonymous: boolean } | null;
};
