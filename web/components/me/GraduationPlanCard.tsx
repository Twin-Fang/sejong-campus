"use client";

import { useEffect, useState } from "react";
import { Skeleton, THREE } from "@/components/Skeleton";
import { SectionFailed } from "@/components/state/AppStates";
import { getGraduationPlan, type GraduationPlan } from "@/lib/api";
import a from "./academic.module.css";

/** "그래서 무엇을 해야 하는지". AI가 졸업까지 남은 요건을 보고 먼저 할 일을 정리한다. 처음에는 몇 초가 걸린다. */
export function GraduationPlanCard() {
  const [plan, setPlan] = useState<GraduationPlan | null>(null);
  const [failed, setFailed] = useState(false), [tries, setTries] = useState(0);
  useEffect(() => {
    let alive = true;
    getGraduationPlan().then((value) => { if (alive) setPlan(value); }, () => { if (alive) setFailed(true); });
    return () => { alive = false; };
  }, [tries]);
  return (
    <section className={a.plan} aria-busy={!plan && !failed}>
      <h2>먼저 할 일</h2>
      {plan ? (
        <>
          <p>{plan.headline}</p>
          {plan.steps.length ? <ol>{plan.steps.map((it) => <li key={it.title}><b>{it.title}</b><span>{it.reason}</span></li>)}</ol> : null}
          <small>남은 학점, 졸업 인증, 필수과목 이름만 AI에 보내 정리했어요. 신청하기 전에 학과 사무실에 확인해 주세요.</small>
        </>
      ) : failed ? <SectionFailed message="지금은 할 일을 정리하지 못했어요. 남은 요건은 아래에서 볼 수 있어요." onRetry={() => { setFailed(false); setTries((n) => n + 1); }} /> : (
        <>
          <p>AI가 남은 요건을 살펴보고 있어요.</p>
          <ol inert>{THREE.map((i) => <li key={i}><b><Skeleton w="60%" /></b><span><Skeleton w="90%" /></span></li>)}</ol>
        </>
      )}
    </section>
  );
}
