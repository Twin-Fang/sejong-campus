import Link from "next/link";
import { useState } from "react";
import { Button } from "@/components/Button";
import { clubApi, type RecruitApplication } from "@/lib/api";
import { byDay, interviewTime, isChangeWaiting, isInterviewee } from "@/lib/interview";
import { dayText } from "@/lib/meet";
import { toast } from "@/lib/toast";
import { clock } from "@/lib/when";
import s from "../../../../clubs.module.css";
import r from "../../../../recruit.module.css";
import { Choose } from "./Choose";
import type { StageProps } from "./InterviewPlan";
import { Mover, seatedAt } from "./Mover";

/** 면접하는 단계: 시간 변경 요청, 시간표, 메모, 최종 결과 정하기 */
export function InterviewMeet({ clubId, found, busy, run }: Omit<StageProps, "ask">) {
  const { postId, process, applications, interview } = found, [moving, setMoving] = useState<string | null>(null);
  const people = applications.filter((it) => isInterviewee(process, it) && it.interview.sent), changes = people.filter((it) => isChangeWaiting(it.interview));
  const mover = (it: RecruitApplication) => moving === it.id ? <Mover clubId={clubId} found={found} application={it} busy={busy} run={run} onDone={() => setMoving(null)} /> : null;
  if (!people.length || !interview) return <p className={s.quiet}>면접 시간을 확정하면 여기에서 시간표를 보고 결과를 정해요.</p>;
  return (
    <>
      {changes.length ? (
        <section className={s.section}>
          <h2>시간을 바꿔 달라고 했어요 <small>{changes.length}명</small></h2>
          {changes.map((it) => (
            <div key={it.id} className={r.ask}>
              <strong>{it.name} · {interviewTime(it.interview.at!)}</strong>
              <p>{it.interview.changeReason}</p>
              <div><Button disabled={busy} onClick={() => void run(() => clubApi.keepInterview(clubId, postId, it.id)).then((ok) => { if (ok) toast("그대로 두고 학생에게 알렸어요"); })}>그대로 두기</Button><Button onClick={() => setMoving(moving === it.id ? null : it.id)}>{moving === it.id ? "닫기" : "시간 옮기기"}</Button></div>
              {mover(it)}
            </div>
          ))}
        </section>
      ) : null}
      <section className={s.section}>
        <h2>시간표</h2>
        <p className={s.note}>{interview.place} · 이름을 누르면 지원서를 보고 메모할 수 있어요.</p>
        {byDay(interview.slots.filter((slot) => seatedAt(people, slot).length)).map(([day, slots]) => (
          <div key={day}>
            <p className={r.day}>{dayText(day)}</p>
            <ul className={r.people}>
              {slots.flatMap((slot) => seatedAt(people, slot).map((it) => (
                <li key={it.id}><time>{clock(slot)}</time><Link href={`/clubs/${clubId}/manage/recruits/${postId}/${it.id}`} className={r.person}><strong>{it.name}</strong><small>{it.memo ?? "메모를 남겨 보세요"}</small></Link><Choose clubId={clubId} postId={postId} application={it} busy={busy} run={run} /></li>
              )))}
            </ul>
          </div>
        ))}
      </section>
    </>
  );
}
