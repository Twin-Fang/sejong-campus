"use client";

import Link from "next/link";
import { use, useCallback, useState } from "react";
import { BackLink } from "@/components/BackLink";
import { Button } from "@/components/Button";
import c from "@/components/community/community.module.css";
import ui from "@/components/ui.module.css";
import { clubApi, type RecruitApplication } from "@/lib/api";
import { applicationCount, decidedCount, decisionState, recruitPeriod, sendAsk } from "@/lib/club";
import { currentStep, isActive, isDocument, stepsOf } from "@/lib/interview";
import { toast } from "@/lib/toast";
import { whenLabel } from "@/lib/when";
import s from "../../../../clubs.module.css";
import { ClubFailed } from "../../../../ClubFailed";
import { ClubRowsSkeleton } from "../../../../ClubSkeleton";
import r from "../../../../recruit.module.css";
import { RecruitSteps } from "../../../../RecruitSteps";
import { useConfirm } from "../../../../useConfirm";
import { useMemberPage } from "../../../../useMemberPage";
import { WriteDialog } from "../../../../WriteDialog";
import { Choose } from "./Choose";
import { InterviewMeet } from "./InterviewMeet";
import { InterviewPlan } from "./InterviewPlan";

const FILTERS: { label: string; test: (it: RecruitApplication) => boolean }[] = [
  { label: "모두", test: () => true }, { label: "정하기 전", test: (it) => isActive(it) && !it.decision }, { label: "합격", test: (it) => it.decision === "ACCEPTED" || it.documentPassed }, { label: "불합격", test: (it) => it.decision === "REJECTED" },
];
const about = (it: RecruitApplication) => [it.major, it.grade && `${it.grade}학년`, whenLabel(it.submittedAt)].filter(Boolean).join(" · ");
const stateOf = (it: RecruitApplication) => (it.documentPassed && isActive(it) ? "서류에 합격했어요" : decisionState(it));

/** 모집 글 하나를 단계마다 본다: 지원서, 면접 시간, 면접, 최종 결과 */
export default function ApplicationsPage({ params }: { params: Promise<{ id: string; postId: string }> }) {
  const { id, postId } = use(params), { ask, dialog } = useConfirm(), base = `/clubs/${id}/manage`, [picked, setPicked] = useState<number | null>(null), [filter, setFilter] = useState(0), [sending, setSending] = useState(false);
  const { found, failure, busy, run } = useMemberPage(id, useCallback((club: string) => clubApi.getApplications(club, postId), [postId]));
  if (failure) return <ClubFailed failure={failure} what="지원서를" />;
  if (!found) return <ClubRowsSkeleton />;
  const { title, summary, applications, process } = found.data, steps = stepsOf(process), current = currentStep(found.data), last = steps.length - 1, step = picked ?? current, ready = summary.readyAccepted + summary.readyRejected;
  const send = (message: string) => run(async () => { const { accepted, rejected } = await clubApi.sendResults(id, postId, message); toast(accepted + rejected ? `${decidedCount(accepted, rejected)}에게 결과를 보냈어요` : "이미 모두 보냈어요"); setPicked(null); });
  const shown = step === last ? applications.filter((it) => it.resultSentAt || it.withdrawn) : applications.filter(FILTERS[filter].test);
  return (
    <div className={s.page}>
      <BackLink className={`${c.back} hit`} home={`${base}/recruits`} />
      <h1>{title}</h1>
      <p className={s.note}>{recruitPeriod(found.data)}<br />{applicationCount(summary)}</p>
      <RecruitSteps process={process} current={current} viewing={step} onPick={setPicked} />
      {process !== "DOCUMENT" && step === 1 ? <InterviewPlan clubId={id} found={found.data} busy={busy} run={run} ask={ask} />
        : process !== "DOCUMENT" && step === 2 ? <InterviewMeet clubId={id} found={found.data} busy={busy} run={run} />
        : (
          <section className={s.section}>
            <h2>{step === last ? "끝난 지원서" : "지원서"} <small>{step === last ? shown.length : summary.total}</small></h2>
            {step !== last && applications.length ? <div className={r.filters} role="group" aria-label="지원서 거르기">{FILTERS.map((it, i) => <button key={it.label} type="button" aria-pressed={filter === i} onClick={() => setFilter(i)}>{it.label} {applications.filter(it.test).length}</button>)}</div> : null}
            {shown.length ? (
              <ul className={r.people}>
                {shown.map((it) => (
                  <li key={it.id}>
                    <Link href={`${base}/recruits/${postId}/${it.id}`} className={r.person}><strong>{it.name}</strong><small>{about(it)}</small>{it.memo ? <small>{it.memo}</small> : null}{isDocument(process, it) ? null : <small>{stateOf(it)}</small>}</Link>
                    {isDocument(process, it) ? <Choose clubId={id} postId={postId} application={it} busy={busy} run={run} /> : null}
                  </li>
                ))}
              </ul>
            ) : <p className={s.quiet}>{step === last ? "최종 결과를 보내면 여기에 보여요." : applications.length ? "다른 묶음을 골라 보세요." : "지원서가 오면 여기에 보여요."}</p>}
            {process === "INTERVIEW" && step === 0 && applications.some(isActive) ? <div className={s.pair}><Button variant="danger" onClick={() => setPicked(1)}>면접 시간 정하기</Button></div> : null}
          </section>
        )}
      <div className={s.acts} style={{ marginTop: 20 }}>
        {summary.total ? <a href={clubApi.applicationsFileUrl(id, postId)} download className={ui.btn}>파일로 내려받기</a> : null}
        <Link href={`${base}/posts/${postId}`} className={ui.btn}>모집 글 고치기</Link>
      </div>
      {ready ? <div className={s.dock}><Button variant="main" disabled={busy} onClick={() => setSending(true)}>{ready}명에게 결과 보내기</Button></div> : null}
      {sending ? <WriteDialog {...sendAsk(found.data)} field={summary.readyAccepted ? "합격한 학생에게 보낼 말 (없어도 돼요)" : undefined} optional max={300} label="결과 보내기" onClose={() => setSending(false)} onSend={send} /> : null}
      {dialog}
    </div>
  );
}
