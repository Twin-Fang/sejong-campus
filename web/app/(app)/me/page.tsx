"use client";

import { useEffect, useRef, useState, useSyncExternalStore } from "react";
import s from "@/components/me/me.module.css";
import { AcademicSection } from "@/components/me/AcademicSection";
import { AiSection } from "@/components/ai/AiSection";
import { AccountSection } from "@/components/me/AccountSection";
import { CompetencySection } from "@/components/me/CompetencySection";
import { CommunitySection } from "@/components/me/CommunitySection";
import { CreditSection } from "@/components/me/CreditSection";
import { FinanceSection } from "@/components/me/FinanceSection";
import { EligibleNow, type Eligible } from "@/components/me/EligibleNow";
import { IntroductionSection } from "@/components/me/IntroductionSection";
import { MenuSheet, SideMenu } from "@/components/me/MeMenu";
import { meGroups, VIEWS, type View } from "@/components/me/views";
import m from "@/components/me/menu.module.css";
import { SummaryRows, type Loaded } from "@/components/me/SummaryRows";
import { SectionFailed } from "@/components/state/AppStates";
import { getMe, getAcademic, getActivity, getCompetency, getCredit, getRecommended, getTimetables, type Academic, type Competency, type Credit, type Timetables } from "@/lib/api";
import { reasonOf } from "@/lib/community";
import { useMe, useSetMe } from "@/lib/me";
import { PROFILE_FIELDS } from "@/lib/profileFields";
import { getSchedule, type ScheduleRow } from "@/lib/schedule";

const GROUPS = meGroups();
const WAITING = { value: null, failed: "" };
const failedWith = (err: unknown) => ({ value: null, failed: reasonOf(err) });

const onHash = (changed: () => void) => { addEventListener("hashchange", changed); return () => removeEventListener("hashchange", changed); };
const useHash = () => useSyncExternalStore(onHash, () => location.hash.slice(1), () => "");

/** 내 정보. 첫 화면은 "내 조건으로 지금 무엇을 할 수 있는지"에 답하고, 나머지는 메뉴나 한 줄 요약을 누르면 연다(#time, #grades, #finance, #competency, #profile, #community, #ai, #account). */
export default function MePage() {
  const me = useMe(), setMe = useSetMe(), hash = useHash();
  const [eligible, setEligible] = useState<Loaded<Eligible>>(WAITING);
  const [academic, setAcademic] = useState<Loaded<Academic>>(WAITING);
  const [timetables, setTimetables] = useState<Loaded<Timetables>>(WAITING);
  const [competency, setCompetency] = useState<Loaded<Competency>>(WAITING);
  const [schedule, setSchedule] = useState<ScheduleRow[] | null>(null);
  const [credit, setCredit] = useState<Loaded<Credit>>(WAITING);
  // 아직 평점이 없으면 적게 하지 않고 성적을 받는 화면을 연다
  const shown = hash === "gpa" && me.gpa === null ? "grades" : hash;
  const view = (Object.keys(VIEWS) as View[]).find((key) => key === shown) ?? null;
  const [academicChanges, setAcademicChanges] = useState(0);
  // 조건이나 관심 분야를 고치거나 학교 성적을 새로 받으면(철회해도) 지원할 수 있는 공지가 달라져서 다시 받는다. 받는 동안에는 앞의 값을 그대로 보인다
  useEffect(() => {
    let alive = true;
    Promise.all([getActivity(), getRecommended()]).then(
      ([{ eligibleNow, unlocks }, recommended]) => { if (alive) setEligible({ value: { eligibleNow, unlocks, recommended }, failed: "" }); },
      (err) => { if (alive) setEligible(failedWith(err)); });
    return () => { alive = false; };
  }, [me.gpa, me.language, me.secondMajor, me.interests, academicChanges]);
  useEffect(() => {
    let alive = true;
    getAcademic().then((value) => { if (alive) setAcademic({ value, failed: "" }); }, (err) => { if (alive) setAcademic(failedWith(err)); });
    getTimetables().then((value) => { if (alive) setTimetables({ value, failed: "" }); }, (err) => { if (alive) setTimetables(failedWith(err)); });
    getCompetency().then((value) => { if (alive) setCompetency({ value, failed: "" }); }, (err) => { if (alive) setCompetency(failedWith(err)); });
    getSchedule(Promise.resolve([])).then((rows) => { if (alive) setSchedule(rows); });
    return () => { alive = false; };
  }, []);
  // 자정이 지나 일일 보상을 받으면 내 정보가 바뀐다. 그때 잔액과 내역도 다시 받는다
  useEffect(() => {
    let alive = true;
    getCredit().then((value) => { if (alive) setCredit({ value, failed: "" }); }, (err) => { if (alive) setCredit((now) => (now.value ? now : failedWith(err))); });
    return () => { alive = false; };
  }, [me]);
  // 자세한 화면을 열면 맨 위부터 보이고, 화면 낭독기도 제목부터 읽는다
  const title = useRef<HTMLHeadingElement>(null);
  useEffect(() => { if (view) { scrollTo(0, 0); title.current?.focus({ preventScroll: true }); } }, [view]);
  if (!view) {
    return (
      <div className={m.frame}>
        <SideMenu groups={GROUPS} current="eligible" />
        <div className={s.page}>
          <MenuSheet groups={GROUPS} current="eligible" title="지원할 공지" />
          <EligibleNow found={eligible.value} failed={eligible.failed} asked={PROFILE_FIELDS.find((it) => it.key === hash)?.key ?? null} />
          <SummaryRows academic={academic} timetables={timetables} competency={competency} schedule={schedule} credit={credit} />
        </div>
      </div>
    );
  }
  return (
    <div className={m.frame}>
      <SideMenu groups={GROUPS} current={view} />
      <div className={s.detail}>
        <MenuSheet groups={GROUPS} current={view} title={VIEWS[view].title} titleRef={title} />
        <p className={s.about}>{VIEWS[view].about}</p>
        {view === "account" ? <AccountSection />
          : view === "ai" ? <AiSection />
          : view === "community" ? <CommunitySection />
          : view === "credit" ? (credit.value ? <CreditSection key={credit.value.histories.content[0]?.id} first={credit.value} /> : credit.failed ? <SectionFailed message={`크레딧을 불러오지 못했어요. ${credit.failed}`} /> : null)
          : view === "profile" ? <IntroductionSection />
          : view === "finance" ? <FinanceSection />
          : view === "competency" ? <CompetencySection found={competency.value} failed={competency.failed} onChange={(value) => setCompetency({ value, failed: "" })} />
          : <AcademicSection part={view} timetables={timetables} found={academic.value} failed={academic.failed} onChange={(value) => { setAcademic({ value, failed: "" }); setAcademicChanges((n) => n + 1); getMe().then((next) => { if (next) setMe(next); }, () => {}); }} />}
      </div>
    </div>
  );
}
