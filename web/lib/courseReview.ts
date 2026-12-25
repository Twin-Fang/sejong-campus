import { getTimetables, getWritableCourses, searchLectures, type ExamStyle, type Workload } from "./api";

export const WORKLOADS: [Workload, string][] = [["LOW", "적어요"], ["MEDIUM", "보통이에요"], ["HIGH", "많아요"]];
export const EXAMS: [ExamStyle, string][] = [["NONE", "없어요"], ["ONCE", "한 번"], ["TWICE", "두 번"], ["MORE", "세 번 이상"]];
export const workloadLabel = (value: Workload) => WORKLOADS.find(([key]) => key === value)![1];
export const examLabel = (value: ExamStyle) => EXAMS.find(([key]) => key === value)![1];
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
