"use client";

import { useEffect, useRef, useState, useSyncExternalStore } from "react";
import s from "@/components/me/me.module.css";
import { BackLink } from "@/components/BackLink";
import { AcademicSection } from "@/components/me/AcademicSection";
import { AccountSection } from "@/components/me/AccountSection";
import { CompetencySection } from "@/components/me/CompetencySection";
import { EligibleNow, type Eligible } from "@/components/me/EligibleNow";
import { SummaryRows, type Loaded } from "@/components/me/SummaryRows";
import { getAcademic, getActivity, getCompetency, getRecommended, type Academic, type Competency } from "@/lib/api";
import { useMe } from "@/lib/me";
import { PROFILE_FIELDS } from "@/lib/profileFields";
import { getSchedule, type ScheduleRow } from "@/lib/schedule";

const VIEWS = { time: "시간표", grades: "성적과 졸업 요건", competency: "역량 점수", account: "계정" } as const;
type View = keyof typeof VIEWS;
const WAITING = { value: null, failed: false };

const onHash = (changed: () => void) => { addEventListener("hashchange", changed); return () => removeEventListener("hashchange", changed); };
const useHash = () => useSyncExternalStore(onHash, () => location.hash.slice(1), () => "");

/** 내 정보. 첫 화면은 "내 조건으로 지금 무엇을 할 수 있는지"에 답하고, 나머지는 한 줄씩 두고 누르면 연다(#time, #grades, #competency, #account). */
export default function MePage() {
  const me = useMe(), hash = useHash();
  const view = hash in VIEWS ? (hash as View) : null;
  const [eligible, setEligible] = useState<Loaded<Eligible>>(WAITING);
  const [academic, setAcademic] = useState<Loaded<Academic>>(WAITING);
  const [competency, setCompetency] = useState<Loaded<Competency>>(WAITING);
  const [schedule, setSchedule] = useState<ScheduleRow[] | null>(null);
  const [academicChanges, setAcademicChanges] = useState(0);
  // 조건을 고치거나 학교 성적을 새로 받으면(철회해도) 지원할 수 있는 공지가 달라져서 다시 받는다. 받는 동안에는 앞의 값을 그대로 보인다
  useEffect(() => {
    let alive = true;
    Promise.all([getActivity(), getRecommended()]).then(
      ([{ eligibleNow, unlocks }, recommended]) => { if (alive) setEligible({ value: { eligibleNow, unlocks, recommended }, failed: false }); },
      () => { if (alive) setEligible({ value: null, failed: true }); });
    return () => { alive = false; };
  }, [me.gpa, me.language, me.secondMajor, academicChanges]);
  useEffect(() => {
    let alive = true;
    getAcademic().then((value) => { if (alive) setAcademic({ value, failed: false }); }, () => { if (alive) setAcademic({ value: null, failed: true }); });
    getCompetency().then((value) => { if (alive) setCompetency({ value, failed: false }); }, () => { if (alive) setCompetency({ value: null, failed: true }); });
    getSchedule(Promise.resolve([])).then((rows) => { if (alive) setSchedule(rows); });
    return () => { alive = false; };
  }, []);
  // 자세한 화면을 열면 맨 위부터 보이고, 화면 낭독기도 제목부터 읽는다
  const title = useRef<HTMLHeadingElement>(null);
  useEffect(() => { if (view) { scrollTo(0, 0); title.current?.focus({ preventScroll: true }); } }, [view]);

  if (!view) {
    return (
      <div className={s.page}>
        <EligibleNow found={eligible.value} failed={eligible.failed} asked={PROFILE_FIELDS.find((it) => it.key === hash)?.key ?? null} />
        <SummaryRows academic={academic} competency={competency} schedule={schedule} />
      </div>
    );
  }
  return (
    <div className={s.detail}>
      <BackLink className={`${s.back} hit`} />
      <h1 ref={title} tabIndex={-1}>{VIEWS[view]}</h1>
      {view === "account" ? <AccountSection />
        : view === "competency" ? <CompetencySection found={competency.value} failed={competency.failed} onChange={(value) => setCompetency({ value, failed: false })} />
        : <AcademicSection part={view} found={academic.value} failed={academic.failed} onChange={(value) => { setAcademic({ value, failed: false }); setAcademicChanges((n) => n + 1); }} />}
    </div>
  );
}
