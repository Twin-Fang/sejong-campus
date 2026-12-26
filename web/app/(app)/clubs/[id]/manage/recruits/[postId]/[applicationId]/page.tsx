"use client";

import { use, useCallback } from "react";
import { BackLink } from "@/components/BackLink";
import { Button } from "@/components/Button";
import c from "@/components/community/community.module.css";
import m from "@/components/market/market.module.css";
import { clubApi, type RecruitApplication, type RecruitDecision } from "@/lib/api";
import { DECISION_LABELS } from "@/lib/club";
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
      <label className={m.area} style={{ marginTop: 8 }}>지원한 학생에게는 보이지 않아요<textarea rows={3} maxLength={200} value={text} onChange={(e) => setText(e.target.value)} /></label>
      <div className={s.acts}><Button disabled={busy || text.trim() === (memo ?? "")} onClick={() => onSave(text.trim())}>메모 저장하기</Button></div>
    </section>
  );
}

/** 지원서 하나: 답을 읽고 합격인지 정한다 */
export default function ApplicationPage({ params }: { params: Promise<{ id: string; postId: string; applicationId: string }> }) {
  const { id, postId, applicationId } = use(params);
  const { found, failure, busy, run } = useMemberPage(id, useCallback((club: string) => clubApi.getApplication(club, postId, applicationId), [postId, applicationId]));
  if (failure) return <ClubFailed failure={failure} what="지원서를" />;
  if (!found) return <ClubRowsSkeleton />;
  const { data: application } = found, { decision, resultSentAt } = application;
  const decide = (next: RecruitDecision) => void run(() => clubApi.decide(id, postId, applicationId, next === decision ? null : next));
  return (
    <div className={s.page}>
      <BackLink className={`${c.back} hit`} home={`/clubs/${id}/manage/recruits/${postId}`} />
      <h1>{application.name}</h1>
      <p className={s.note}>{[application.studentId, application.major, application.grade && `${application.grade}학년`, `${whenLabel(application.submittedAt)}에 지원했어요`].filter(Boolean).join(" · ")}</p>
      <section className={s.section}>
        <h2>답</h2>
        {application.answers?.length ? <Answers answers={application.answers} /> : <p className={s.note}>질문 없이 받은 지원서예요.</p>}
      </section>
      <section className={s.section}>
        <h2>{decision ? DECISION_LABELS[decision] : "합격인지 정해 주세요"}</h2>
        {resultSentAt ? <p className={s.note}>{whenLabel(resultSentAt)}에 결과를 보냈어요.</p> : (
          <>
            <p className={s.note}>결과를 보내기 전까지 바꿀 수 있고, 지원한 학생에게는 보이지 않아요. 고른 것을 다시 누르면 정하기 전으로 돌아가요.</p>
            <div className={s.pair}>{CHOICES.map((it) => <Button key={it} variant={decision === it ? "danger" : "neutral"} aria-pressed={decision === it} disabled={busy} onClick={() => decide(it)}>{DECISION_LABELS[it]}</Button>)}</div>
          </>
        )}
      </section>
      <Memo application={application} busy={busy} onSave={(memo) => void run(() => clubApi.changeMemo(id, postId, applicationId, memo)).then((ok) => { if (ok) toast(memo ? "메모를 저장했어요" : "메모를 지웠어요"); })} />
    </div>
  );
}
