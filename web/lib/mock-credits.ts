// 크레딧 API의 고정 응답. 새로 고치면 처음으로 돌아간다.
import type { Credit, CreditHistory, CreditMember } from "./api";
import { fail, getAdminMe, wait } from "./mock-admin";

let histories: CreditHistory[] = [
  { id: "c1", label: "가입 크레딧", amount: 100, balance: 100, reason: null, handledBy: null, createdAt: "2026-12-23T09:00:00Z" },
];
const credit = (): Credit => {
  const balance = histories[0].balance;
  return { balance, paid: 0, earned: balance, histories: { content: histories, page: { size: 20, number: 0, totalElements: histories.length, totalPages: 1 } } };
};

export const getCredit = (): Promise<Credit> => wait(credit());
export async function searchCreditMembers(query: string): Promise<CreditMember[]> {
  await getAdminMe();
  return wait([{ id: "m1", studentId: "20990001", name: "테스트학생2", major: "컴퓨터공학과" }].filter((m) => m.studentId.startsWith(query) || m.name.startsWith(query)));
}
export async function getMemberCredit(): Promise<Credit> {
  await getAdminMe();
  return wait(credit());
}
export async function adjustCredit(amount: number, reason: string): Promise<Credit> {
  const { username } = await getAdminMe();
  const balance = histories[0].balance + amount;
  if (balance < 0) return fail(409, "INSUFFICIENT_CREDIT", "남은 크레딧보다 많이 쓸 수 없어요.");
  histories = [{ id: `c${histories.length + 1}`, label: "운영자 조정", amount, balance, reason, handledBy: username, createdAt: new Date().toISOString() }, ...histories];
  return wait(credit());
}
