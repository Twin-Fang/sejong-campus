"use client";

import { useRouter } from "next/navigation";
import { use, useCallback, useState } from "react";
import { useGoBack } from "@/components/BackLink";
import { Button } from "@/components/Button";
import c from "@/components/community/community.module.css";
import { Icon } from "@/components/Icon";
import m from "@/components/market/market.module.css";
import { useAskLeave } from "@/components/meet/useAskLeave";
import { clubApi, sendEventForm, type ClubEvent } from "@/lib/api";
import { eventTime } from "@/lib/club";
import { attempt } from "@/lib/community";
import { useKept } from "@/lib/kept";
import { toast } from "@/lib/toast";
import { useLoad } from "@/lib/useLoad";
import { AnswerField } from "../../../../AnswerField";
import s from "../../../../clubs.module.css";
import { ClubFailed } from "../../../../ClubFailed";
import { ClubRowsSkeleton } from "../../../../ClubSkeleton";
import { FeeCard, FeeNotice } from "../../../../FeeCard";
import { PhotoPick } from "../../../../PhotoPick";

type Written = { answers: Record<string, string[]>; receiptId: string | null };

function Write({ clubId, event }: { clubId: string; event: ClubEvent }) {
  const { questions, fee } = event.form!, mine = event.myApplication, edit = !!mine?.submittedAt, paid = mine?.payment?.status === "PAID", home = `/clubs/${clubId}/events/${event.id}`;
  const router = useRouter(), goBack = useGoBack(home), [first] = useState<Written>(() => ({ answers: Object.fromEntries(mine?.answers.map((it) => [it.questionId, it.values]) ?? []), receiptId: mine?.payment?.receiptId ?? null }));
  const [written, setWritten] = useKept("application", first), [sending, setSending] = useState(false), { answers, receiptId } = written;
  const leave = useAskLeave(!sending && JSON.stringify(written) !== JSON.stringify(first), edit ? "저장하지 않고 나갈까요?" : "신청하지 않고 나갈까요?", edit ? "고친 답이 사라져요." : "적은 답이 사라져요.");
  const left = questions.filter((it) => it.required && !answers[it.id]?.some((value) => value.trim())).length;
  async function send(e: React.FormEvent) {
    e.preventDefault();
    if (left || sending) return;
    setSending(true);
    if (await attempt(() => sendEventForm(clubId, event.id, { answers: questions.map((it) => ({ questionId: it.id, values: answers[it.id] ?? [] })), receiptId }, edit))) { toast(edit ? "신청서를 고쳤어요" : "신청했어요"); router.replace(home); }
    else setSending(false);
  }
  return (
    <form className={s.page} onSubmit={(e) => void send(e)}>
      <button type="button" className={`${c.back} hit`} onClick={() => leave.ask(goBack)}><Icon name="arrow" />뒤로</button>
      <h1>{event.name}</h1>
      <p className={s.note}>{[eventTime(event), event.place].filter(Boolean).join(" · ")}</p>
      <p className={s.note} style={{ marginTop: 4 }}>신청하면 {event.clubs[0].name} 운영진에게 학번, 이름, 학과, 학년과 답이 함께 보여요.</p>
      {fee ? (
        <section className={s.section}>
          <h2>참가비</h2>
          {paid ? <p className={s.note}>참가비를 냈어요.</p> : (
            <>
              <FeeCard fee={fee} />
              {fee.receipt ? <><p className={s.label}>송금 캡처 <small>나중에 올려도 돼요</small></p><PhotoPick label="송금 캡처" purpose="CLUB_EVENT_RECEIPT" fileId={receiptId} onChange={(id) => setWritten({ ...written, receiptId: id })} /></> : null}
              <FeeNotice clubName={event.clubs[0].name} receipt={fee.receipt} />
            </>
          )}
        </section>
      ) : null}
      {questions.length ? <section className={s.section}><h2>질문</h2><div className={m.form}>{questions.map((it) => <AnswerField key={it.id} question={it} values={answers[it.id] ?? []} onChange={(values) => setWritten({ ...written, answers: { ...answers, [it.id]: values } })} />)}</div></section> : null}
      <div className={c.dock}>
        {left ? <p className={s.note} style={{ margin: "0 0 8px" }}>꼭 답할 질문이 {left}개 남았어요</p> : null}
        <Button type="submit" variant="main" disabled={!!left || sending}>{sending ? "보내고 있어요" : edit ? "고친 신청서 저장하기" : "신청하기"}</Button>
      </div>
      {leave.dialog}
    </form>
  );
}

/** 참석 신청서를 쓰거나 고친다 */
export default function ApplyPage({ params }: { params: Promise<{ id: string; eventId: string }> }) {
  const { id, eventId } = use(params), { value: event, failure } = useLoad(useCallback(() => clubApi.getEvent(id, eventId), [id, eventId]));
  if (failure) return <ClubFailed failure={failure} what="신청서를" />;
  if (!event) return <ClubRowsSkeleton />;
  if (event.form && event.answerOpen) return <Write clubId={id} event={event} />;
  return <div className={s.page}><h1>{event.name}</h1><p className={s.quiet}>{event.canceled ? "취소한 행사예요." : event.form ? "신청을 받는 시간이 끝났어요." : "신청서 없이 참석을 받는 행사예요."}</p></div>;
}
