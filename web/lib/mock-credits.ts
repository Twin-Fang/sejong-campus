// 크레딧 API의 고정 응답. 새로 고치면 처음으로 돌아간다.
import type { Credit, CreditHistory, CreditHistoryType, CreditMember, CreditRewards, CreditStats, CreditSummary, MemberCreditHistoryPage } from "./api";
import { fail, getAdminMe, wait } from "./mock-admin";

let histories: CreditHistory[] = [
  { id: "c2", label: "일일 보상", amount: 5, balance: 105, reason: null, handledBy: null, createdAt: "2026-12-23T09:01:00Z" },
  { id: "c1", label: "가입 크레딧", amount: 100, balance: 100, reason: null, handledBy: null, createdAt: "2026-12-23T09:00:00Z" },
];
const LABELS: Record<CreditHistoryType, string> = { SIGNUP: "가입 크레딧", DAILY: "일일 보상", QUESTION: "AI 질문", QUESTION_REFUND: "AI 질문 돌려받음", REVIEW: "강의평 작성", REVIEW_DELETED: "강의평 삭제", LIKE: "좋아요 받음", EXAM_UPLOAD: "족보 올리기", EXAM_LIKE: "족보 좋아요 받음", EXAM_PURCHASE: "족보 구매", EXAM_SALE: "족보 판매", EXAM_REFUND: "족보 환불", EXAM_TAKE_BACK: "족보 크레딧 회수", CHARGE: "크레딧 충전", CHARGE_REFUND: "충전 환불", MISSION: "미션 보상", STREAK: "연속 출석", EVENT: "이벤트 보상", INVITE: "친구 초대", INVITE_TAKE_BACK: "친구 초대 회수", ADMIN: "크레딧 조정" };
const member: CreditMember = { id: "m1", studentId: "20990001", name: "테스트학생2", major: "컴퓨터공학과" };
const found = (query: string) => member.studentId.startsWith(query) || member.name.startsWith(query);
const credit = (): Credit => {
  const balance = histories[0].balance;
  return { balance, paid: 0, earned: balance, examDebt: 0, histories: { content: histories, page: { size: 20, number: 0, totalElements: histories.length, totalPages: 1 } } };
};

export const getCredit = (): Promise<Credit> => wait(credit());
/** 미션 고정 응답이 받은 크레딧을 내역에 남긴다 */
export function earnMock(type: CreditHistoryType, amount: number, reason: string): void {
  histories = [{ id: `c${histories.length + 1}`, label: LABELS[type], amount, balance: histories[0].balance + amount, reason, handledBy: null, createdAt: new Date().toISOString() }, ...histories];
}
export const mockBalance = () => histories[0].balance;
export const getCreditRewards = (): Promise<CreditRewards> => wait({ daily: 5, examLike: 5, examSale: 300 });
export async function searchCreditMembers(query: string): Promise<CreditMember[]> {
  await getAdminMe();
  return wait(found(query) ? [member] : []);
}
export async function searchCreditHistories(query: string, type: CreditHistoryType | null): Promise<MemberCreditHistoryPage> {
  await getAdminMe();
  const content = found(query) ? histories.filter((h) => !type || h.label === LABELS[type]).map((history) => ({ member, history })) : [];
  return wait({ content, page: { size: 20, number: 0, totalElements: content.length, totalPages: 1 } });
}
export async function getMemberCredit(): Promise<Credit> {
  await getAdminMe();
  return wait(credit());
}
export async function getCreditSummary(): Promise<CreditSummary> {
  await getAdminMe();
  return wait({ balance: histories[0].balance, todayGiven: histories[0].balance, todayUsed: 0, todayAnswers: 12, dailyAnswers: 2000, memberCount: 1 });
}
export async function getCreditStats(): Promise<CreditStats> {
  await getAdminMe();
  return wait({ rows: [{ label: "가입 크레딧", given: 1200, used: 0 }, { label: "일일 보상", given: 430, used: 0 }, { label: "AI 질문", given: 0, used: 260 }, { label: "시간표 마법사", given: 0, used: 40 }], freeQuestions: 74 });
}
export async function grantCreditToAll(amount: number, reason: string): Promise<void> {
  await adjustCredit(amount, reason);
}
export async function adjustCredit(amount: number, reason: string): Promise<Credit> {
  const { username } = await getAdminMe();
  const balance = histories[0].balance + amount;
  if (balance < 0) return fail(409, "INSUFFICIENT_CREDIT", "남은 크레딧보다 많이 쓸 수 없어요.");
  histories = [{ id: `c${histories.length + 1}`, label: "크레딧 조정", amount, balance, reason, handledBy: username, createdAt: new Date().toISOString() }, ...histories];
  return wait(credit());
}
