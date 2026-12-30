import { useState } from "react";
import { Button } from "@/components/Button";
import { clubApi, type RecruitApplication, type RecruitApplications } from "@/lib/api";
import { answeredCount, byDay, isInterviewee, unplacedReason } from "@/lib/interview";
import { dayText } from "@/lib/meet";
import { toast } from "@/lib/toast";
import { clock, whenLabel } from "@/lib/when";
import s from "../../../../clubs.module.css";
import r from "../../../../recruit.module.css";
import { Slots } from "../../../../Slots";
import type { useConfirm } from "../../../../useConfirm";
import { InterviewForm } from "./InterviewForm";
import { Mover, seatedAt } from "./Mover";

export type StageProps = { clubId: string; found: RecruitApplications; busy: boolean; run: (action: () => Promise<unknown>) => Promise<boolean>; ask: ReturnType<typeof useConfirm>["ask"] };

/** 면접 시간을 열고, 답을 모아 시간표를 짜서 알리는 단계 */
export function InterviewPlan({ clubId, found, busy, run, ask }: StageProps) {
  const { postId, process, applications, interview } = found, [editing, setEditing] = useState(false), [moving, setMoving] = useState<string | null>(null);
  const people = applications.filter((it) => isInterviewee(process, it)), sent = people.filter((it) => it.interview.sent), open = people.filter((it) => !it.interview.sent);
  const save = (input: Parameters<typeof clubApi.saveInterview>[2]) => void run(() => clubApi.saveInterview(clubId, postId, input)).then((ok) => { if (ok) { setEditing(false); toast(interview ? "면접 시간을 고쳤어요" : "면접 시간을 열었어요"); } });
  if (!interview || editing) return <InterviewForm old={interview} count={open.length} fixed={sent.length > 0} busy={busy} onSave={save} onClose={interview ? () => setEditing(false) : undefined} />;
  const answered = answeredCount(open), waiting = open.filter((it) => !it.interview.available), planned = open.filter((it) => it.interview.at), left = open.filter((it) => !it.interview.at), drafted = planned.length > 0;
  const plan = () => void run(() => clubApi.planInterview(clubId, postId));
  const confirm = () => ask({
    title: `${planned.length}명에게 면접 시간을 알릴까요?`, label: "확정하고 알리기",
    desc: `알린 뒤에도 한 명씩 옮길 수 있고, 옮기면 그 학생에게 다시 알려요.${left.length ? ` 시간을 못 정한 ${left.length}명에게는 알리지 않아요.` : ""}`,
    run: () => run(() => clubApi.confirmInterview(clubId, postId)).then((ok) => { if (ok) toast("면접 시간을 알렸어요"); }),
  });
  const mover = (it: RecruitApplication) => moving === it.id ? <Mover clubId={clubId} found={found} application={it} busy={busy} run={run} onDone={() => setMoving(null)} /> : null;
  const moveButton = (it: RecruitApplication, label: string) => <Button aria-expanded={moving === it.id} onClick={() => setMoving(moving === it.id ? null : it.id)}>{moving === it.id ? "닫기" : label}</Button>;
  return (
    <>
      <section className={s.section}>
        <h2>{open.length ? `${open.length}명 중 ${answered}명이 답했어요` : sent.length ? "면접 시간을 모두 알렸어요" : "면접할 학생이 아직 없어요"}</h2>
        <p className={s.note}>{interview.answerOpen ? `${whenLabel(interview.answerUntil)}까지 답을 받아요.` : "답을 받는 때가 지났어요. 남은 학생의 시간은 직접 정할 수 있어요."} {interview.place}</p>
        <div className={s.acts}>
          {waiting.length && interview.answerOpen ? <Button disabled={busy} onClick={() => void run(() => clubApi.remindInterview(clubId, postId)).then((ok) => { if (ok) toast("답하지 않은 학생에게 알렸어요. 하루에 한 번만 보내요"); })}>답 안 한 {waiting.length}명에게 다시 알리기</Button> : null}
          <Button onClick={() => setEditing(true)}>{sent.length ? "장소와 마감 고치기" : "면접 시간 고치기"}</Button>
        </div>
        {!drafted && open.length ? (
          <>
            <Slots slots={interview.slots} isEmpty={(slot) => !open.some((it) => it.interview.available?.includes(slot))} noteOf={(slot) => { const able = open.filter((it) => it.interview.available?.includes(slot)).length; return able ? `${able}명 돼요` : "없어요"; }} />
            <div className={s.pair}><Button variant="danger" disabled={busy || !answered} onClick={plan}>{waiting.length && answered ? `답한 ${answered}명으로 시간표 짜기` : "시간표 짜기"}</Button></div>
          </>
        ) : null}
      </section>
      {left.length && (drafted || sent.length > 0 || !interview.answerOpen) ? (
        <section className={s.section}>
          <h2>시간을 못 정했어요 <small>{left.length}명</small></h2>
          <ul className={r.people}>{left.map((it) => <li key={it.id}><div className={r.person}><strong>{it.name}</strong><small>{unplacedReason(it.interview)}</small></div>{moveButton(it, "시간 정하기")}{mover(it)}</li>)}</ul>
        </section>
      ) : null}
      {drafted ? (
        <section className={s.section}>
          <h2>시간표</h2>
          <p className={s.note}>학생이 고른 시간에 맞춰 짰어요. 확정하기 전에는 학생에게 보이지 않아요.</p>
          {byDay(interview.slots.filter((slot) => seatedAt(planned, slot).length)).map(([day, slots]) => (
            <div key={day}>
              <p className={r.day}>{dayText(day)}</p>
              <ul className={r.people}>{slots.flatMap((slot) => seatedAt(planned, slot).map((it) => <li key={it.id}><time>{clock(slot)}</time><div className={r.person}><strong>{it.name}</strong><small>{[it.major, it.grade && `${it.grade}학년`].filter(Boolean).join(" · ")}</small></div>{moveButton(it, "옮기기")}{mover(it)}</li>))}</ul>
            </div>
          ))}
          <div className={s.pair}><Button disabled={busy} onClick={plan}>다시 짜기</Button><Button variant="danger" disabled={busy} onClick={confirm}>시간 확정하기</Button></div>
        </section>
      ) : null}
    </>
  );
}
