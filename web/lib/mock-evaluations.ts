// 강의평가의 고정 응답. 학교에 아무것도 보내지 않는다. 등록한 것은 화면을 새로 고치면 처음으로 돌아간다.
// sessionStorage의 cg_mock_case가 school-login이면 접속 끊김, evaluation-closed면 기간 아님, evaluation-fail이면 등록 확인 실패가 나온다.
import { ApiError, type EvaluationCourse, type EvaluationDraft, type EvaluationForm, type EvaluationTerm } from "./api";
import { checkSchool, isCase } from "./mock-classrooms";

const wait = <T,>(value: T) => new Promise<T>((r) => setTimeout(() => r(value), 300));
let courses: EvaluationCourse[] = [
  { courseNumber: "000001", section: "001", name: "운영체제", surveys: [{ instructor: "김세종", done: false }], opinion: "LEFT" },
  { courseNumber: "000002", section: "002", name: "캡스톤디자인", surveys: [{ instructor: "이세종", done: true }, { instructor: "박세종", done: false }], opinion: "DONE" },
  { courseNumber: "000003", section: "001", name: "자기주도창의전공", surveys: [], opinion: "LEFT" },
  { courseNumber: "000004", section: "001", name: "데이터베이스", surveys: [{ instructor: "최세종", done: true }], opinion: "DONE" },
];
const AGREE = ["매우 그렇다", "그렇다", "보통", "그렇지 않다", "전혀 그렇지 않다"].map((label, i) => ({ value: `03${5 - i}`, label }));
const COUNT = ["0회", "1회", "2회", "3회", "4회 이상"].map((label, i) => ({ value: `02${5 - i}`, label }));
const QUESTIONS = [
  { number: 1, text: "수업이 매시간 충실하게 진행되었다.", options: AGREE },
  { number: 2, text: "강의에 대해 전반적으로 만족하며, 동기나 후배에게도 추천하고 싶다.", options: AGREE },
  { number: 3, text: "보강을 하지 않은 휴강이 ( )회 있었다.", options: COUNT },
];

export async function getEvaluations(): Promise<EvaluationTerm> {
  checkSchool();
  const period = { term: { year: 2026, code: "20", name: "2학기" }, from: "2026-12-08", to: "2027-01-02" };
  return wait(isCase("evaluation-closed") ? { ...period, open: false, courses: [] } : { ...period, open: true, courses });
}
export const getEvaluationForm = (course: EvaluationCourse): Promise<EvaluationForm> =>
  wait({ surveys: course.surveys.filter((it) => !it.done).map(({ instructor }) => ({ instructor, questions: QUESTIONS, written: [] })), reviewed: course.courseNumber === "000001" });
export const draftEvaluation = (course: EvaluationCourse): Promise<EvaluationDraft> =>
  wait({ surveys: course.surveys.filter((it) => !it.done).map(({ instructor }) => ({ instructor, answers: [{ number: 1, value: "034" }, { number: 2, value: "035" }] })), good: "예시를 들어 설명해 주셔서 어려운 개념도 이해하기 쉬웠어요.", improve: "" });

const change = (course: EvaluationCourse, edit: (it: EvaluationCourse) => EvaluationCourse) => {
  if (isCase("evaluation-fail")) throw new ApiError(502, "EVALUATION_UNCONFIRMED", "등록됐는지 확인하지 못했어요. 학사정보시스템에서 먼저 확인해 주세요.");
  courses = courses.map((it) => (it.courseNumber === course.courseNumber ? edit(it) : it));
};
export async function submitSurvey(course: EvaluationCourse, instructor: string): Promise<void> {
  change(course, (it) => ({ ...it, surveys: it.surveys.map((survey) => (survey.instructor === instructor ? { ...survey, done: true } : survey)) }));
  return wait(undefined);
}
export async function submitOpinion(course: EvaluationCourse): Promise<void> {
  change(course, (it) => ({ ...it, opinion: "DONE" }));
  return wait(undefined);
}
