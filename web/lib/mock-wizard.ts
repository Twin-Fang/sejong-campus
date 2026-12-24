// 시간표 마법사의 고정 응답. 금요일을 비우면 만들지 못하는 경우를 흉내 낸다.
import type { CurriculumStatus, Lecture, WizardCondition, WizardCourse, WizardPlan, WizardStart, WizardWish } from "./api";

const wait = <T,>(value: T): Promise<T> => new Promise((resolve) => setTimeout(() => resolve(value), 400));
const course = (n: number, name: string, category: string, reason: string): WizardCourse => ({ courseNumber: `00000${n}`, name, credits: 3, category, reason });
const lecture = (n: number, name: string, category: string, days: string, start: string, end: string): Lecture =>
  ({ key: `00000${n}-001-1`, courseNumber: `00000${n}`, section: "001", name, category, credits: 3, department: "컴퓨터공학과", gradeLevel: "3", instructor: "홍길동", room: "센B201", slots: [...days].map((day) => ({ day, start, end })) });
const toPlan = (lectures: Lecture[], title: string, description: string): WizardPlan => ({ lectures, credits: lectures.length * 3, title, description, firstClass: "10:30", rating: 4.3 });
const A = [lecture(1, "운영체제", "전필", "월수", "10:30", "12:00"), lecture(3, "데이터베이스", "전선", "화목", "13:30", "15:00"), lecture(5, "세계사", "균필", "화", "15:00", "18:00")];

export const start = (): Promise<WizardStart> => wait({
  grade: 3, known: true, verified: true, scheduled: true, price: 10,
  required: [course(1, "운영체제", "전공필수", "전공필수 · 3학년 과목이에요")],
  suggested: [course(3, "데이터베이스", "전공선택", "전공선택 · 3학년 과목이에요"), course(5, "세계사", "균형교양", "균형교양 · 역사와사상 영역이에요 (수강편람 40쪽)")],
});
export const readWish = (condition: WizardCondition): Promise<WizardWish> =>
  wait({ condition: { ...condition, startAfter: "10:00", blocks: [{ day: "수", start: "17:00", end: "24:00" }] }, add: [], remove: [], unsupported: ["팀플이 많은 수업인지는 학교 자료로 알 수 없어요."], credit: { balance: 90 } });
export const plan = (condition: WizardCondition): Promise<{ plans: WizardPlan[]; problems: string[] }> => wait(condition.freeDays.includes("화")
  ? { plans: [], problems: ["'화요일 비우기' 조건을 빼면 만들 수 있어요."] }
  : { plans: [toPlan(A, "금요일이 비어요", "수업 사이에 한 시간 넘게 비는 날이 없어요."), toPlan(A.slice(0, 2), "화, 금요일이 비어요", "가장 길게는 화요일 12:00부터 13:30까지 비어요.")], problems: [] });
export const getCurriculum = (): Promise<CurriculumStatus> => wait({ source: "2026-2학기 수강편람_20260812.pdf", years: [2022, 2023, 2024, 2025, 2026], courseCount: 274, checkCount: 278, uploadedBy: null, uploadedAt: null, unmatched: [] });
export const getCurriculumFile = (): Promise<unknown> => wait({ source: "2026-2학기 수강편람_20260812.pdf" });
export const uploadCurriculum = (content: string): Promise<{ saved: boolean; problems: string[] }> =>
  wait(content.startsWith("{") ? { saved: true, problems: [] } : { saved: false, problems: ["파일을 읽지 못했어요. 지금 쓰는 파일과 모양이 같은 JSON인지 확인해 주세요."] });
