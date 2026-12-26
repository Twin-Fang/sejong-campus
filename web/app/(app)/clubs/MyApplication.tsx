import Link from "next/link";
import { Button } from "@/components/Button";
import ui from "@/components/ui.module.css";
import { cancelEventForm, changeEventReceipt, uploadedUrl, type ClubEvent, type MyEventApplication } from "@/lib/api";
import { myPaymentText, toAnswered } from "@/lib/eventForm";
import { didAgo } from "@/lib/community";
import { whenLabel } from "@/lib/when";
import { Answers } from "./Answers";
import s from "./clubs.module.css";
import { FeeCard, FeeNotice } from "./FeeCard";
import { PhotoPick } from "./PhotoPick";
import type { useConfirm } from "./useConfirm";

export type Act = (action: () => Promise<unknown>, done: string) => Promise<void>;
type Props = { clubId: string; event: ClubEvent; mine: MyEventApplication; busy: boolean; act: Act };

/** 내 참가비의 상태와, 아직 내지 않았으면 계좌와 캡처 올리기 */
export function MyPayment({ clubId, event, mine: { submittedAt, payment }, act }: Props) {
  const fee = event.form!.fee, unpaid = payment?.status === "UNPAID" || payment?.status === "AGAIN";
  return (
    <section className={s.section}>
      <h2>{submittedAt ? didAgo(submittedAt, "신청했어요") : "신청했어요"}</h2>
      {payment && fee && !(unpaid && event.canceled) ? (
        <>
          <div className={s.status} data-state={payment.status} role="status"><b>{myPaymentText(payment, fee).title}</b><p>{myPaymentText(payment, fee).about}</p></div>
          {unpaid ? <FeeCard fee={fee} /> : null}
          {/* eslint-disable-next-line @next/next/no-img-element -- 로그인 쿠키로 받는 사진이라 Next 이미지 서버를 거치지 않는다 */}
          {payment.receiptId ? <div className={s.picked}><a href={uploadedUrl(payment.receiptId)} target="_blank" rel="noopener noreferrer"><img src={uploadedUrl(payment.receiptId)} alt="내가 올린 송금 캡처 (새 창에서 크게 보기)" className={s.thumb} /></a><p className={s.note}>내가 올린 캡처</p></div> : null}
          {unpaid && fee.receipt ? <><div style={{ marginTop: 12 }}><PhotoPick label="송금 캡처" action={payment.receiptId ? "캡처 다시 올리기" : undefined} purpose="CLUB_EVENT_RECEIPT" fileId={null} onChange={(id) => { if (id) void act(() => changeEventReceipt(clubId, event.id, id), "캡처를 올렸어요"); }} /></div><FeeNotice clubName={event.clubs[0].name} receipt /></> : null}
        </>
      ) : null}
    </section>
  );
}

/** 내가 쓴 답과 고치기, 취소하기. 낸 참가비가 있으면 운영진이 취소한다 */
export function MyAnswers({ clubId, event, mine: { answers, payment }, busy, act, ask }: Props & { ask: ReturnType<typeof useConfirm>["ask"] }) {
  const questions = event.form!.questions, paid = payment?.status === "PAID";
  const cancel = () => ask({ title: "신청을 취소할까요?", desc: `쓴 답${event.form!.fee?.receipt ? "과 캡처를" : "을"} 지워요. 기한 안에 다시 신청할 수 있어요.`, label: "신청 취소하기", run: () => act(() => cancelEventForm(clubId, event.id), "신청을 취소했어요") });
  return (
    <section className={s.section}>
      {questions.length ? <><h2>내가 쓴 답</h2><Answers answers={toAnswered(questions, answers)} urlOf={uploadedUrl} /></> : null}
      {event.answerOpen ? (
        <>
          <p className={s.note}>{whenLabel(event.answerUntil ?? event.startsAt)}까지 고치거나 취소할 수 있어요.{paid ? " 참가비를 냈으면 운영진과 이야기한 뒤 취소할 수 있어요." : ""}</p>
          <div className={s.acts}><Link href={`/clubs/${clubId}/events/${event.id}/apply`} className={ui.btn}>신청서 고치기</Link>{paid ? null : <Button disabled={busy} onClick={cancel}>신청 취소하기</Button>}</div>
        </>
      ) : event.canceled ? null : <p className={s.note}>답을 받는 시간이 끝났어요. 바꿀 일이 있으면 운영진에게 알려 주세요.</p>}
    </section>
  );
}
