"use client";

import Link from "next/link";
import { useRouter, useSearchParams } from "next/navigation";
import { use, useCallback, useState } from "react";
import { BackLink } from "@/components/BackLink";
import { Button } from "@/components/Button";
import c from "@/components/community/community.module.css";
import { Sheet } from "@/components/community/Sheet";
import ui from "@/components/ui.module.css";
import { clubApi } from "@/lib/api";
import { applicantAbout, filterApplicants, nextWaiting, noReceiptText, PAYMENT_LABELS, RECEIPT_REASONS, toAnswered, toFilter, won } from "@/lib/eventForm";
import { toast } from "@/lib/toast";
import { Answers } from "../../../../../Answers";
import s from "../../../../../clubs.module.css";
import { ClubFailed } from "../../../../../ClubFailed";
import { ClubRowsSkeleton } from "../../../../../ClubSkeleton";
import { useConfirm } from "../../../../../useConfirm";
import { useMemberPage } from "../../../../../useMemberPage";

/** 캡처를 다시 올려 달라고 할 까닭을 고른다 */
function AgainSheet({ name, busy, onSend, onClose }: { name: string; busy: boolean; onSend: (reason: string) => void; onClose: () => void }) {
  const [reason, setReason] = useState(RECEIPT_REASONS[0]);
  return (
    <Sheet title="왜 다시 올려야 해요?" desc={`고른 까닭을 ${name} 님에게 알려요.`} onClose={onClose} action={<Button variant="danger" disabled={busy} onClick={() => onSend(reason)}>다시 요청하기</Button>}
      form={<fieldset className={s.options} style={{ marginBottom: 16 }} aria-label="까닭">{RECEIPT_REASONS.map((it) => <label key={it} className={s.option}><input type="radio" name="reason" checked={reason === it} onChange={() => setReason(it)} /><span>{it}</span></label>)}</fieldset>} />
  );
}

/** 신청서 하나. 송금 캡처와 답을 함께 보고 참가비를 표시하면 확인을 기다리는 다음 사람으로 넘어간다 */
export default function ApplicantPage({ params }: { params: Promise<{ id: string; eventId: string; applicantId: string }> }) {
  const { id, eventId, applicantId } = use(params), router = useRouter(), filter = toFilter(useSearchParams().get("state")), { ask, dialog } = useConfirm(), [asking, setAsking] = useState(false);
  const { found, failure, busy, run } = useMemberPage(id, useCallback((club: string) => clubApi.getApplicants(club, eventId), [eventId]));
  const list = `/clubs/${id}/events/${eventId}/applications`;
  if (failure) return <ClubFailed failure={failure} what="신청서를" />;
  if (!found) return <ClubRowsSkeleton />;
  const { data } = found, person = data.applicants.find((it) => it.id === applicantId), fee = data.form.fee, questions = data.form.questions;
  if (!person) return <div className={s.page}><BackLink className={`${c.back} hit`} home={list} /><h1>신청서를 찾지 못했어요</h1><p className={s.quiet}>신청을 취소했을 수 있어요. 목록에서 다시 골라 주세요.</p></div>;
  const kept = filterApplicants(data.applicants, fee ? filter : "ALL"), queue = kept.includes(person) ? kept : data.applicants, at = queue.indexOf(person), { payment, state } = person;
  const open = (next?: { id: string }) => router.replace(next ? `${list}/${next.id}?state=${filter}` : `${list}?state=${filter}`);
  const mark = async (status: "PAID" | "AGAIN", reason?: string) => {
    const next = nextWaiting(queue, person.id);
    if (!await run(() => clubApi.changePayment(id, eventId, person.id, status, reason))) return;
    setAsking(false);
    toast(status === "PAID" ? `${person.name} 님을 냈어요로 표시했어요` : `${person.name} 님에게 다시 올려 달라고 알렸어요`);
    open(next);
  };
  const undo = async () => { if (await run(() => clubApi.changePayment(id, eventId, person.id, "WAITING"))) toast("확인하기 전으로 돌렸어요"); };
  const cancel = () => ask({
    title: `${person.name} 님의 신청을 취소할까요?`, desc: payment?.status === "PAID" ? "쓴 답을 지우고 본인에게 알려요. 참가비를 낸 기록과 캡처는 남아요." : "쓴 답과 참가비 기록을 지우고 본인에게 알려요.", label: "신청 취소하기",
    run: async () => { if (await run(() => clubApi.cancelApplicant(id, eventId, person.id))) { toast("신청을 취소했어요"); open(); } },
  });
  const step = (to: number, label: string) => queue[to] ? <Link replace href={`${list}/${queue[to].id}?state=${filter}`} className={ui.btn}>{label}</Link> : <Button disabled>{label}</Button>;
  const receipt = payment?.receiptId ? clubApi.applicantFileUrl(id, eventId, person.id, payment.receiptId) : null;
  return (
    <div className={`${s.page} ${s.wide}`}>
      <BackLink className={`${c.back} hit`} home={`${list}?state=${filter}`} />
      <div className={s.person}>
        <div><h1>{person.name}</h1><p className={s.note}>{applicantAbout(person, new Set(data.applicants.map((it) => it.clubName).filter(Boolean)).size > 1)}</p></div>
        <nav aria-label="신청한 사람 넘기기"><span>{at + 1} / {queue.length}</span>{step(at - 1, "앞사람")}{step(at + 1, "다음 사람")}</nav>
      </div>
      <div className={payment ? s.split : undefined}>
        {/* eslint-disable-next-line @next/next/no-img-element -- 로그인 쿠키로 받는 사진이라 Next 이미지 서버를 거치지 않는다 */}
        {payment ? receipt ? <a key={receipt} href={receipt} target="_blank" rel="noopener noreferrer" className={s.receipt}><img src={receipt} alt={`${person.name}의 송금 캡처 (새 창에서 크게 보기)`} /></a> : <p className={s.receipt}>{noReceiptText(person, data)}</p> : null}
        <div>
          {payment && fee ? (
            <section className={`${s.section} ${s.mark}`}>
              <h2>참가비 {won(payment.amount)} · <span className={s.paid} data-state={payment.status}>{PAYMENT_LABELS[payment.status]}</span></h2>
              {payment.reason ? <p className={s.note}>{payment.reason}</p> : null}
              <div className={s.pair}>
                {payment.status === "PAID" ? <Button disabled={busy} onClick={() => void undo()}>표시한 것 되돌리기</Button> : <>
                  {payment.status === "WAITING" && state === "ACTIVE" && !data.canceled ? <Button disabled={busy} onClick={() => setAsking(true)}>다시 요청하기</Button> : null}
                  <Button variant="danger" disabled={busy} onClick={() => void mark("PAID")}>냈어요로 표시</Button>
                </>}
              </div>
            </section>
          ) : null}
          {person.submittedAt ? (
            <section className={s.section}>
              <h2>답</h2>
              {questions.length ? <Answers answers={toAnswered(questions, person.answers)} urlOf={(file) => clubApi.applicantFileUrl(id, eventId, person.id, file)} /> : <p className={s.note}>질문 없이 받은 신청이에요.</p>}
              <div className={s.acts}><Button disabled={busy} onClick={cancel}>신청 취소하기</Button></div>
            </section>
          ) : null}
        </div>
      </div>
      {asking ? <AgainSheet name={person.name} busy={busy} onSend={(reason) => void mark("AGAIN", reason)} onClose={() => setAsking(false)} /> : null}
      {dialog}
    </div>
  );
}
