"use client";

import Link from "next/link";
import { use } from "react";
import { BackLink } from "@/components/BackLink";
import c from "@/components/community/community.module.css";
import { Icon, type IconName } from "@/components/Icon";
import { clubApi, getClubHome, getManagedClub, type ClubTask } from "@/lib/api";
import { taskRow } from "@/lib/club";
import { currentStep, isActive, nextTask } from "@/lib/interview";
import s from "../../clubs.module.css";
import { ClubFailed } from "../../ClubFailed";
import { ClubRowsSkeleton } from "../../ClubSkeleton";
import r from "../../recruit.module.css";
import { RecruitSteps } from "../../RecruitSteps";
import { Row } from "../../Rows";
import { useMemberPage } from "../../useMemberPage";
import { JoinRow } from "./JoinRow";

/** 지금 할 일을 모은다. 결과를 기다리는 지원자가 있는 모집은 단계와 함께 따로 보인다 */
async function load(clubId: string) {
  const [home, roster, club, joins] = await Promise.all([getClubHome(clubId), clubApi.getRoster(clubId), getManagedClub(clubId), clubApi.getJoinRequests(clubId)]);
  const recruits = await Promise.all(club.posts.filter((it) => it.applyType === "IN_APP").map((it) => clubApi.getApplications(clubId, it.id)));
  return { home, roster: roster.summary, joins: joins.requests.length, recruits: recruits.filter((it) => it.applications.some(isActive)) };
}

const GUIDES = "manage/guides";
const QUICK: { path: string; icon: IconName; label: string }[] = [
  { path: "notices/new", icon: "bell", label: "공지 쓰기" }, { path: "events/new", icon: "calendar", label: "행사 만들기" }, { path: "polls/new", icon: "bars", label: "투표 만들기" }, { path: "manage/invite", icon: "link", label: "초대하기" },
];
const MENU: { title: string; items: { path: string; label: string }[] }[] = [
  { title: "모집", items: [{ path: "manage/recruits", label: "모집과 지원서" }, { path: "manage/posts", label: "소개와 소식" }] },
  { title: "부원", items: [{ path: "manage/roster", label: "부원과 명부" }, { path: "manage/managers", label: "운영진" }, { path: "manage/invite", label: "초대 링크" }] },
  { title: "활동", items: [{ path: "notices", label: "공지" }, { path: "events", label: "행사" }, { path: "polls", label: "투표" }, { path: "rooms", label: "채팅방" }] },
  { title: "설정", items: [{ path: GUIDES, label: "세종캠퍼스 안내" }, { path: "manage/transfer", label: "다음 운영진에게 넘기기" }] },
];

/** 운영진 페이지의 첫 화면: 지금 할 일과 메뉴 */
export default function ManagePage({ params }: { params: Promise<{ id: string }> }) {
  const { id } = use(params), { found, failure } = useMemberPage(id, load);
  if (failure) return <ClubFailed failure={failure} what="동아리를" />;
  if (!found) return <ClubRowsSkeleton />;
  const { home, roster, recruits, joins } = found.data, base = `/clubs/${id}`;
  const invitations = home.tasks.filter((it) => it.type === "EVENT_INVITATION"), guides = home.tasks.filter((it) => it.type === "GUIDE");
  const row = (task: ClubTask) => { const { title, about, href } = taskRow(id, task); return <Row key={href} href={href} title={title} state={about} todo />; };
  return (
    <div className={s.page}>
      <BackLink className={`${c.back} hit`} home={base} />
      <h1>{home.name} 관리</h1>
      <p className={s.note}>{home.memberCount}명이 함께하고 있어요</p>
      <nav className={r.quick} aria-label="바로 하기">{QUICK.map(({ path, icon, label }) => <Link key={path} href={`${base}/${path}`} className="hit"><Icon name={icon} />{label}</Link>)}</nav>
      {recruits.map((it) => (
        <section key={it.postId} className={s.section}>
          <h2>{it.title}</h2>
          <RecruitSteps process={it.process} current={currentStep(it)} />
          <ul className={`${s.rows} ${s.menu}`}><Row href={`${base}/manage/recruits/${it.postId}`} title={nextTask(it) || "지원자 보기"} /></ul>
        </section>
      ))}
      {joins + roster.corrections + roster.unconfirmed + invitations.length + guides.length ? (
        <section className={s.section}>
          <h2>지금 할 일</h2>
          <ul className={s.rows}>
            {joins ? <JoinRow clubId={id} count={joins} grade={home.grade} /> : null}
            {guides.map(row)}
            {roster.corrections ? <Row href={`${base}/manage/roster`} title={`명부에 고칠 점 ${roster.corrections}개`} state="부원이 보낸 내용을 확인해 주세요" todo /> : null}
            {invitations.map(row)}
            {roster.unconfirmed ? <Row href={`${base}/manage/roster`} title={`명부 확인 전 ${roster.unconfirmed}명`} about="명부 화면에서 확인을 부탁할 수 있어요" /> : null}
          </ul>
        </section>
      ) : null}
      {MENU.map(({ title, items }) => (
        <nav key={title} className={s.section} aria-label={title}>
          <h2>{title}</h2>
          {/* 안내는 회장과 부회장만 본다 */}
          <ul className={`${s.rows} ${s.menu}`}>{items.filter((it) => it.path !== GUIDES || home.grade !== "STAFF").map(({ path, label }) => <Row key={path} href={`${base}/${path}`} title={label} />)}</ul>
        </nav>
      ))}
    </div>
  );
}
