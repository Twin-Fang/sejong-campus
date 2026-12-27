import type { ClubApplicant, ClubApplicantState, ClubEventApplications, ClubEventFee, ClubPayment, ClubPaymentStatus, FormAnswer, RecruitQuestion } from "./api";
import { whenLabel } from "./when";

export const won = (amount: number) => `${amount.toLocaleString("ko-KR")}원`;
export const PAYMENT_LABELS: Record<ClubPaymentStatus, string> = { UNPAID: "내지 않음", WAITING: "확인 전", AGAIN: "다시 기다려요", PAID: "냈어요" };
export const STATE_LABELS: Record<ClubApplicantState, string> = { ACTIVE: "", LEFT: "동아리에서 나갔어요", CANCELED: "신청을 취소했어요", WITHDRAWN: "탈퇴했어요" };
/** 캡처를 다시 올려야 하는 까닭 */
export const RECEIPT_REASONS = ["금액이 달라요", "보낸 사람 이름이 달라요", "캡처가 흐려서 읽기 어려워요", "다른 사진이에요"];

/** 내 참가비의 지금 상태 */
export function myPaymentText({ status, reason }: ClubPayment, { receipt }: ClubEventFee): { title: string; about: string } {
  if (status === "PAID") return { title: "참가비를 냈어요", about: "확인이 끝났어요. 행사에서 만나요." };
  if (status === "WAITING") return { title: "참가비를 확인하고 있어요", about: "확인하면 알려 드릴게요." };
  if (status === "AGAIN") return { title: "캡처를 다시 올려 주세요", about: reason ?? "" };
  return { title: "참가비를 보내 주세요", about: receipt ? "보낸 뒤 캡처를 올려 주세요. 현금으로 냈으면 운영진이 확인하고 표시해요." : "보내면 운영진이 확인하고 알려 드려요." };
}

export type PaymentFilter = "ALL" | "WAITING" | "PAID" | "UNPAID";
export const PAYMENT_FILTERS: { value: PaymentFilter; label: string }[] = [{ value: "ALL", label: "모두" }, { value: "WAITING", label: "확인 전" }, { value: "PAID", label: "냈음" }, { value: "UNPAID", label: "내지 않음" }];
export const toFilter = (value: string | null) => PAYMENT_FILTERS.find((it) => it.value === value)?.value ?? "ALL";
/** 캡처를 다시 기다리는 사람도 아직 내지 않은 사람이다 */
export const filterApplicants = (applicants: ClubApplicant[], filter: PaymentFilter) => applicants.filter(({ payment }) => filter === "ALL" || payment?.status === filter || (filter === "UNPAID" && payment?.status === "AGAIN"));
/** 다시 알리면 받을 사람 수. 동아리에서 나갔거나 취소한 사람에게는 알리지 않는다 */
export const unpaidCount = (applicants: ClubApplicant[]) => filterApplicants(applicants, "UNPAID").filter((it) => it.state === "ACTIVE").length;
/** 표시한 뒤에 볼, 확인을 기다리는 다음 사람. 뒤에 없으면 앞에서 찾는다 */
export function nextWaiting(queue: ClubApplicant[], id: string): ClubApplicant | undefined {
  const at = queue.findIndex((it) => it.id === id);
  return [...queue.slice(at + 1), ...queue.slice(0, at)].find((it) => it.payment?.status === "WAITING");
}
/** 캡처를 받는 행사에서 캡처 없이 냈다고 표시한 사람 */
export const isCash = ({ payment, state }: ClubApplicant, { form }: ClubEventApplications) => state !== "WITHDRAWN" && !!form.fee?.receipt && payment?.status === "PAID" && !payment.receiptId;
export const applicantWhen = ({ state, submittedAt }: ClubApplicant) => [submittedAt ? `${whenLabel(submittedAt)}에 신청했어요` : "", STATE_LABELS[state]].filter(Boolean).join(" · ");
export const applicantAbout = (it: ClubApplicant, together: boolean) => [it.studentId, it.major, it.grade && `${it.grade}학년`, together ? it.clubName : "", applicantWhen(it)].filter(Boolean).join(" · ");
/** 캡처 자리가 비었을 때의 글 */
export function noReceiptText(it: ClubApplicant, event: ClubEventApplications): string {
  if (it.state === "WITHDRAWN") return "탈퇴해서 캡처와 답을 지웠어요. 참가비 기록만 남아 있어요.";
  if (!event.form.fee?.receipt) return "캡처 없이 받는 행사예요. 계좌에서 확인한 뒤 표시해 주세요.";
  return isCash(it, event) ? "캡처 없이 냈다고 표시했어요." : "캡처를 올리면 여기에 보여요. 현금으로 받았다면 바로 표시할 수 있어요.";
}
export const toAnswered = (questions: RecruitQuestion[], answers: FormAnswer[]) => questions.map((question) => ({ question, values: answers.find((it) => it.questionId === question.id)?.values ?? [] }));
