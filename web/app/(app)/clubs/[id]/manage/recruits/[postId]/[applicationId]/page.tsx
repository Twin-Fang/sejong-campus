"use client";

import Link from "next/link";
import { use, useCallback } from "react";
import { BackLink } from "@/components/BackLink";
import { Button } from "@/components/Button";
import c from "@/components/community/community.module.css";
import m from "@/components/market/market.module.css";
import ui from "@/components/ui.module.css";
import { clubApi, type RecruitApplication, type RecruitDecision } from "@/lib/api";
import { DECISION_LABELS } from "@/lib/club";
import { interviewTime, isActive, isDocument } from "@/lib/interview";
import { useKept } from "@/lib/kept";
import { toast } from "@/lib/toast";
import { whenLabel } from "@/lib/when";
import { Answers } from "../../../../../Answers";
import s from "../../../../../clubs.module.css";
import { ClubFailed } from "../../../../../ClubFailed";
import { ClubRowsSkeleton } from "../../../../../ClubSkeleton";
import { useMemberPage } from "../../../../../useMemberPage";

const CHOICES: RecruitDecision[] = ["REJECTED", "ACCEPTED"];

function Memo({ application: { memo }, busy, onSave }: { application: RecruitApplication; busy: boolean; onSave: (memo: string) => void }) {
  const [text, setText] = useKept("memo", memo ?? "");
  return (
    <section className={s.section}>
      <h2>메모</h2>
      <label className={m.area} style={{ marginTop: 8 }}>지원한 학생에게는 보이지 않아요<textarea rows={5} maxLength={1000} value={text} onChange={(e) => setText(e.target.value)} /></label>
      <div className={s.acts}><Button disabled={busy || text.trim() === (memo ?? "")} onClick={() => onSave(text.trim())}>메모 저장하기</Button></div>
    </section>
  );
}

/** 지원서 하나: 답을 읽고 합격인지 정한다 */
export default function ApplicationPage({ params }: { params: Promise<{ id: string; postId: string; applicationId: string }> }) {
  const { id, postId, applicationId } = use(params);
  const { found, failure, busy, run } = useMemberPage(id, useCallback(async (club: string) => { const [application, all] = await Promise.all([clubApi.getApplication(club, postId, applicationId), clubApi.getApplications(club, postId)]); return { application, all }; }, [postId, applicationId]));
  if (failure) return <ClubFailed failure={failure} what="지원서를" />;
  if (!found) return <ClubRowsSkeleton />;
  const { application, all } = found.data, { decision, resultSentAt, interview } = application, base = `/clubs/${id}/manage/recruits/${postId}`;
  // 같은 단계의 지원자끼리 넘긴다. 면접 시간을 알렸으면 시간 순서다
  const document = isDocument(all.process, application), peers = all.applications.filter((it) => isActive(it) && isDocument(all.process, it) === document).sort((a, b) => (a.interview.sent && b.interview.sent ? a.interview.at!.localeCompare(b.interview.at!) : 0));
  const index = peers.findIndex((it) => it.id === applicationId), before = peers[index - 1], after = index < 0 ? undefined : peers[index + 1];
  const decide = (next: RecruitDecision) => void run(() => clubApi.decide(id, postId, applicationId, next === decision ? null : next));
  return (
    <div className={s.page}>
      <BackLink className={`${c.back} hit`} home={base} />
      <h1>{application.name}</h1>
      <p className={s.note}>{[application.studentId, application.major, application.grade && `${application.grade}학년`, `${whenLabel(application.submittedAt)}에 지원했어요`].filter(Boolean).join(" · ")}</p>
      {interview.at ? <p className={s.when}>면접 {interviewTime(interview.at)}{interview.sent ? "" : " · 알리기 전이에요"}</p> : null}
      {before || after ? <div className={s.acts}>{before ? <Link href={`${base}/${before.id}`} className={ui.btn} replace>이전 {before.name}</Link> : null}{after ? <Link href={`${base}/${after.id}`} className={ui.btn} replace>다음 {after.name}</Link> : null}</div> : null}
      <section className={s.section}>
        <h2>답</h2>
        {application.answers?.length ? <Answers answers={application.answers} /> : <p className={s.note}>질문 없이 받은 지원서예요.</p>}
      </section>
      <section className={s.section}>
        <h2>{application.withdrawn ? "지원을 포기했어요" : decision ? DECISION_LABELS[decision] : `${document && all.process === "DOCUMENT_INTERVIEW" ? "서류" : "최종"} 결과를 정해 주세요`}</h2>
        {application.withdrawn ? <p className={s.note}>학생이 지원을 포기해서 결과를 보내지 않아요.</p> : resultSentAt ? <p className={s.note}>{whenLabel(resultSentAt)}에 결과를 보냈어요.</p> : (
          <>
            <p className={s.note}>결과를 보내기 전까지 바꿀 수 있고, 지원한 학생에게는 보이지 않아요. 고른 것을 다시 누르면 정하기 전으로 돌아가요.</p>
            <div className={s.pair}>{CHOICES.map((it) => <Button key={it} variant={decision === it ? "danger" : "neutral"} aria-pressed={decision === it} disabled={busy} onClick={() => decide(it)}>{DECISION_LABELS[it]}</Button>)}</div>
          </>
        )}
      </section>
      <Memo key={application.id} application={application} busy={busy} onSave={(memo) => void run(() => clubApi.changeMemo(id, postId, applicationId, memo)).then((ok) => { if (ok) toast(memo ? "메모를 저장했어요" : "메모를 지웠어요"); })} />
    </div>
  );
}
