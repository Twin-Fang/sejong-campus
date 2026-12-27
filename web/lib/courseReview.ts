import { getTimetables, getWritableCourses, searchLectures, type Attendance, type ExamStyle, type Grading, type ReviewDetails, type Teamwork, type Workload } from "./api";

export const WORKLOADS: [Workload, string][] = [["LOW", "적어요"], ["MEDIUM", "보통이에요"], ["HIGH", "많아요"]];
export const EXAMS: [ExamStyle, string][] = [["NONE", "없어요"], ["ONCE", "한 번"], ["TWICE", "두 번"], ["MORE", "세 번 이상"]];
export const TEAMWORKS: [Teamwork, string][] = [["NONE", "없어요"], ["MEDIUM", "보통이에요"], ["HIGH", "많아요"]];
export const GRADINGS: [Grading, string][] = [["GENEROUS", "너그러워요"], ["MEDIUM", "보통이에요"], ["STRICT", "깐깐해요"]];
export const ATTENDANCES: [Attendance, string][] = [["MIXED", "여러 방법으로 확인해요"], ["ROLL_CALL", "이름을 불러요"], ["ASSIGNED_SEAT", "자리로 확인해요"], ["ELECTRONIC", "전자 출결이에요"], ["NONE", "반영하지 않아요"]];
export const workloadLabel = (value: Workload) => WORKLOADS.find(([key]) => key === value)![1];
export const examLabel = (value: ExamStyle) => EXAMS.find(([key]) => key === value)![1];
export const termLabel = (term: { year: number; name: string }) => `${term.year}년 ${term.name}`;
/** 고른 항목만 이름과 함께 준다. 예: ["조모임", "많아요"] */
export const detailLabels = ({ teamwork, grading, attendance, term }: ReviewDetails): [string, string][] => [
  ...TEAMWORKS.filter(([key]) => key === teamwork).map(([, label]): [string, string] => ["조모임", label]),
  ...GRADINGS.filter(([key]) => key === grading).map(([, label]): [string, string] => ["성적", label]),
  ...ATTENDANCES.filter(([key]) => key === attendance).map(([, label]): [string, string] => ["출결", label]),
  ...(term ? [["수강 학기", termLabel(term)] as [string, string]] : []),
];
export const coursePath = (courseNumber: string, instructor: string) => `/reviews/${encodeURIComponent(courseNumber)}/${encodeURIComponent(instructor)}`;
/** 강의평이 없어 이름을 모르는 과목의 이름. 내가 들은 과목에서 찾고, 없으면 이번 학기와 다음 학기의 개설 강의에서 찾는다. */
export async function findCourseName(courseNumber: string): Promise<string | undefined> {
  const { courses } = await getWritableCourses();
  const taken = courses.find((it) => it.courseNumber === courseNumber);
  if (taken) return taken.name;
  const { terms } = await getTimetables();
  const found = await Promise.all(terms.map((term) => searchLectures(term, courseNumber)));
  return found.flatMap((it) => it.lectures).find((it) => it.courseNumber === courseNumber)?.name;
}
