"use client";

import { useEffect, useRef, useState, useSyncExternalStore } from "react";
import s from "@/components/me/me.module.css";
import { AcademicSection } from "@/components/me/AcademicSection";
import { AccountSection } from "@/components/me/AccountSection";
import { CompetencySection } from "@/components/me/CompetencySection";
import { CommunitySection } from "@/components/me/CommunitySection";
import { CreditSection } from "@/components/me/CreditSection";
import { FinanceSection } from "@/components/me/FinanceSection";
import { EligibleNow, type Eligible } from "@/components/me/EligibleNow";
import { IntroductionSection } from "@/components/me/IntroductionSection";
import { MenuSheet, SideMenu, type MenuGroup } from "@/components/me/MeMenu";
import m from "@/components/me/menu.module.css";
import { SummaryRows, type Loaded } from "@/components/me/SummaryRows";
import { getAcademic, getActivity, getCompetency, getCredit, getRecommended, type Academic, type Competency, type Credit } from "@/lib/api";
import { useMe } from "@/lib/me";
import { PROFILE_FIELDS } from "@/lib/profileFields";
import { getSchedule, type ScheduleRow } from "@/lib/schedule";

const VIEWS = {
  time: { title: "시간표", about: "이번 학기에 듣는 수업을 요일과 시간별로 보여 드려요." },
  grades: { title: "성적과 졸업 요건", about: "졸업까지 무엇이 남았고 무엇부터 하면 되는지 알려 드려요." },
  finance: { title: "장학금과 등록금", about: "학기마다 받은 장학금과 낸 등록금을 한곳에 모아 보여 드려요." },
  competency: { title: "역량 점수", about: "두드림에서 모은 점수가 다른 회원들 가운데 어디쯤인지 보여 드려요." },
  credit: { title: "크레딧", about: "남은 크레딧과 받고 쓴 내역을 볼 수 있어요." },
  profile: { title: "프로필", about: "나를 소개하고 다른 학생에게 알려 보세요. 넣고 싶은 것만 넣어도 돼요." },
  community: { title: "커뮤니티 활동", about: "내가 쓴 글과 댓글을 다시 보고, 차단한 학생을 풀 수 있어요." },
  account: { title: "계정", about: "관심 분야와 로그인 상태를 확인하고 로그아웃할 수 있어요." },
} as const;
type View = keyof typeof VIEWS;
const item = (key: View) => ({ key, href: `#${key}`, title: VIEWS[key].title });
const GROUPS: MenuGroup[] = [
  { name: "공지", items: [{ key: "eligible", href: "#", title: "지원할 공지" }, { key: "saved", href: "/saved", title: "저장한 공지" }] },
  { name: "학교생활", items: [item("time"), item("grades"), item("finance"), item("competency")] },
  { name: "나", items: [item("credit"), item("profile"), item("community"), item("account")] },
];
const WAITING = { value: null, failed: false };

const onHash = (changed: () => void) => { addEventListener("hashchange", changed); return () => removeEventListener("hashchange", changed); };
const useHash = () => useSyncExternalStore(onHash, () => location.hash.slice(1), () => "");

/** 내 정보. 첫 화면은 "내 조건으로 지금 무엇을 할 수 있는지"에 답하고, 나머지는 메뉴나 한 줄 요약을 누르면 연다(#time, #grades, #finance, #competency, #profile, #community, #account). */
export default function MePage() {
  const me = useMe(), hash = useHash();
  const [eligible, setEligible] = useState<Loaded<Eligible>>(WAITING);
  const [academic, setAcademic] = useState<Loaded<Academic>>(WAITING);
  const [competency, setCompetency] = useState<Loaded<Competency>>(WAITING);
  const [schedule, setSchedule] = useState<ScheduleRow[] | null>(null);
  // 크레딧을 받지 못했으면 null이고 메뉴에서도 뺀다
  const [credit, setCredit] = useState<Credit | null>(null);
  const views = (Object.keys(VIEWS) as View[]).filter((key) => key !== "credit" || credit);
  const view = views.find((key) => key === hash) ?? null;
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
  // 자정이 지나 일일 보상을 받으면 내 정보가 바뀐다. 그때 잔액과 내역도 다시 받는다
  useEffect(() => {
    let alive = true;
    getCredit().then((value) => { if (alive) setCredit(value); }, () => {});
    return () => { alive = false; };
  }, [me]);
  // 자세한 화면을 열면 맨 위부터 보이고, 화면 낭독기도 제목부터 읽는다
  const title = useRef<HTMLHeadingElement>(null);
  useEffect(() => { if (view) { scrollTo(0, 0); title.current?.focus({ preventScroll: true }); } }, [view]);
  const groups: MenuGroup[] = GROUPS.map(({ name, items }) => ({ name, items: items.filter((it) => it.key !== "credit" || credit) }));
  if (!view) {
    return (
      <div className={m.frame}>
        <SideMenu groups={groups} current="eligible" />
        <div className={s.page}>
          <MenuSheet groups={groups} current="eligible" title="지원할 공지" />
          <EligibleNow found={eligible.value} failed={eligible.failed} asked={PROFILE_FIELDS.find((it) => it.key === hash)?.key ?? null} />
          <SummaryRows academic={academic} competency={competency} schedule={schedule} credit={credit} />
        </div>
      </div>
    );
  }
  return (
    <div className={m.frame}>
      <SideMenu groups={groups} current={view} />
      <div className={s.detail}>
        <MenuSheet groups={groups} current={view} title={VIEWS[view].title} titleRef={title} />
        <p className={s.about}>{VIEWS[view].about}</p>
        {view === "account" ? <AccountSection />
          : view === "community" ? <CommunitySection />
          : view === "credit" ? <CreditSection key={credit!.histories.content[0]?.id} first={credit!} />
          : view === "profile" ? <IntroductionSection />
          : view === "finance" ? <FinanceSection />
          : view === "competency" ? <CompetencySection found={competency.value} failed={competency.failed} onChange={(value) => setCompetency({ value, failed: false })} />
          : <AcademicSection part={view} found={academic.value} failed={academic.failed} onChange={(value) => { setAcademic({ value, failed: false }); setAcademicChanges((n) => n + 1); }} />}
      </div>
    </div>
  );
}
