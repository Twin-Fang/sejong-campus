import { clubApi, type RecruitApplication, type RecruitDecision } from "@/lib/api";
import { DECISION_LABELS } from "@/lib/club";
import r from "../../../../recruit.module.css";

const CHOICES: RecruitDecision[] = ["ACCEPTED", "REJECTED"];

/** 목록에서 바로 합격인지 정한다. 고른 것을 다시 누르면 정하기 전으로 돌아간다 */
export const Choose = ({ clubId, postId, application: { id, name, decision }, busy, run }: { clubId: string; postId: string; application: RecruitApplication; busy: boolean; run: (action: () => Promise<unknown>) => Promise<unknown> }) => (
  <div className={r.choose} role="group" aria-label={`${name}의 결과`}>
    {CHOICES.map((it) => <button key={it} type="button" aria-pressed={decision === it} disabled={busy} onClick={() => void run(() => clubApi.decide(clubId, postId, id, decision === it ? null : it))}>{DECISION_LABELS[it]}</button>)}
  </div>
);
