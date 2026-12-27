// 등록금, 장학금, 이번 학기 성적의 고정 응답. 모두 지어낸 값이다.
// sessionStorage의 cg_mock_case가 school-login이면 학교 접속이 끊긴 경우, grades-closed면 성적 조회 기간이 아닌 경우가 나온다.
import type { CurrentGrades, SchoolFinance } from "./api";
import { checkSchool, isCase } from "./mock-classrooms";

const wait = <T,>(value: T) => new Promise<T>((r) => setTimeout(() => r(value), 400));
const FIRST = { code: "10", name: "1학기" }, SECOND = { code: "20", name: "2학기" };

export async function getSchoolFinance(): Promise<SchoolFinance> {
  checkSchool();
  const scholarship = (name: string, source: string, method: string, amount: number, paidOn: string) => ({ name, source, method, amount, paidOn });
  return wait({ scholarshipTotal: 6_300_000, semesters: [
    { term: { year: 2026, ...SECOND }, payment: { tuition: 4_000_000, deducted: 0, billed: 4_000_000, paid: 4_000_000 }, scholarships: [scholarship("학습공동체 장학금", "교내", "현금지급", 300_000, "2026-12-10")] },
    { term: { year: 2026, ...FIRST }, payment: { tuition: 4_000_000, deducted: 0, billed: 4_000_000, paid: 2_000_000 }, scholarships: [] },
    { term: { year: 2025, ...SECOND }, payment: { tuition: 4_000_000, deducted: 4_000_000, billed: 0, paid: 0 }, scholarships: [scholarship("성적우수 장학금", "교내", "사전감면", 4_000_000, "2025-08-20")] },
    { term: { year: 2025, ...FIRST }, payment: { tuition: 4_000_000, deducted: 2_000_000, billed: 2_000_000, paid: 2_000_000 }, scholarships: [scholarship("국가장학금 1유형", "교외(정부)", "사전감면", 1_500_000, "2025-02-20"), scholarship("세종사랑 장학금", "교내", "사전감면", 500_000, "2025-02-20")] },
  ] });
}

export async function getCurrentGrades(): Promise<CurrentGrades> {
  checkSchool();
  const term = { year: 2026, ...SECOND }, period = { term, from: "2026-12-22", to: "2027-01-05" };
  if (isCase("grades-closed")) return wait({ ...period, open: false, averageGrade: null, earnedCredits: 0, countedCourses: 0, courses: [] });
  const items = (weights: number[], scores: number[]) => ["중간고사", "기말고사", "수시및과제", "출석"].map((name, i) => ({ name, weight: weights[i], score: scores[i] }));
  const hidden = { grade: null, score: null, items: [] };
  return wait({ ...period, open: true, averageGrade: 3.75, earnedCredits: 6, countedCourses: 2, courses: [
    { courseNumber: "000001", name: "운영체제", category: "전필", credits: 3, state: "POSTED", grade: "A0", score: 90.5, items: items([30, 40, 20, 10], [85, 90, 95, 100]) },
    { courseNumber: "000002", name: "데이터베이스", category: "전선", credits: 3, state: "POSTED", grade: "B+", score: 86, items: items([35, 35, 20, 10], [80, 84, 93, 100]) },
    { courseNumber: "000003", name: "인공지능", category: "전선", credits: 3, state: "NOT_POSTED", ...hidden },
    { courseNumber: "000004", name: "캡스톤디자인", category: "전필", credits: 3, state: "EVALUATION_REQUIRED", ...hidden },
  ] });
}
