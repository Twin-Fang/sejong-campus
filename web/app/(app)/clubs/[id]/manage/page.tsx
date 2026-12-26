"use client";

import Link from "next/link";
import { use } from "react";
import { BackLink } from "@/components/BackLink";
import c from "@/components/community/community.module.css";
import { Icon, type IconName } from "@/components/Icon";
import ui from "@/components/ui.module.css";
import { clubApi, getClubHome, getManagedClub, type ClubTask } from "@/lib/api";
import { taskRow } from "@/lib/club";
import s from "../../clubs.module.css";
import { ClubFailed } from "../../ClubFailed";
import { ClubRowsSkeleton } from "../../ClubSkeleton";
import { Row } from "../../Rows";
import { useMemberPage } from "../../useMemberPage";
import { JoinRow } from "./JoinRow";

/** 지금 할 일을 모은다. 새 지원서는 세종캠퍼스로 받는 모집 글마다 센다 */
async function load(clubId: string) {
  const [home, roster, club, joins] = await Promise.all([getClubHome(clubId), clubApi.getRoster(clubId), getManagedClub(clubId), clubApi.getJoinRequests(clubId)]);
  const recruits = await Promise.all(club.posts.filter((it) => it.applyType === "IN_APP").map((it) => clubApi.getApplications(clubId, it.id)));
  return { home, roster: roster.summary, joins: joins.requests.length, recruits: recruits.filter((it) => it.summary.undecided) };
}

const MENU: { path: string; icon: IconName; label: string; about: string }[] = [
  { path: "manage/roster", icon: "list", label: "부원과 명부", about: "가입 신청과 명부를 봐요" },
  { path: "notices", icon: "bell", label: "공지", about: "누가 읽었는지 봐요" },
  { path: "events", icon: "calendar", label: "행사", about: "참석을 받고 다른 동아리를 초대해요" },
  { path: "polls", icon: "bars", label: "투표", about: "부원의 의견을 모아요" },
  { path: "manage/recruits", icon: "flag", label: "모집과 지원서", about: "모집 글을 쓰고 지원서를 봐요" },
  { path: "manage/managers", icon: "people", label: "운영진", about: "회장, 부회장, 운영진을 봐요" },
  { path: "manage/guides", icon: "bell", label: "세종캠퍼스 안내", about: "세종캠퍼스가 보낸 안내를 다시 봐요" },
  { path: "manage/invite", icon: "link", label: "초대 링크", about: "링크로 가입 신청을 받아요" },
  { path: "manage/posts", icon: "pen", label: "소개와 소식", about: "누구나 보는 글을 고쳐요" },
  { path: "rooms", icon: "chat", label: "채팅방", about: "부원과 이야기하는 방을 만들어요" },
  { path: "manage/transfer", icon: "person", label: "다음 운영진에게 넘기기", about: "내가 맡은 일을 넘겨요" },
];

/** 운영진 페이지의 첫 화면: 지금 할 일과 메뉴 */
export default function ManagePage({ params }: { params: Promise<{ id: string }> }) {
  const { id } = use(params), { found, failure } = useMemberPage(id, load);
  if (failure) return <ClubFailed failure={failure} what="동아리를" />;
  if (!found) return <ClubRowsSkeleton />;
  const { home, roster, recruits, joins } = found.data, base = `/clubs/${id}`;
  const invitations = home.tasks.filter((it) => it.type === "EVENT_INVITATION"), guides = home.tasks.filter((it) => it.type === "GUIDE");
  // 안내는 회장과 부회장만 본다
  const menu = MENU.filter((it) => it.path !== "manage/guides" || home.grade !== "STAFF");
  const row = (task: ClubTask) => { const { title, about, href } = taskRow(id, task); return <Row key={href} href={href} title={title} state={about} todo />; };
  return (
    <div className={s.page}>
      <BackLink className={`${c.back} hit`} home={base} />
      <h1>{home.name} 관리</h1>
      <p className={s.note}>{home.memberCount}명이 함께하고 있어요</p>
      {joins + roster.corrections + roster.unconfirmed + recruits.length + invitations.length + guides.length ? (
        <section className={s.section}>
          <h2>지금 할 일</h2>
          <ul className={s.rows}>
            {joins ? <JoinRow clubId={id} count={joins} grade={home.grade} /> : null}
            {guides.map(row)}
            {roster.corrections ? <Row href={`${base}/manage/roster`} title={`명부에 고칠 점 ${roster.corrections}개`} state="부원이 보낸 내용을 확인해 주세요" todo /> : null}
            {recruits.map((it) => <Row key={it.postId} href={`${base}/manage/recruits/${it.postId}`} title={`새 지원서 ${it.summary.undecided}개`} about={it.title} state="합격인지 정해 주세요" todo />)}
            {invitations.map(row)}
            {roster.unconfirmed ? <Row href={`${base}/manage/roster`} title={`명부 확인 전 ${roster.unconfirmed}명`} about="명부 화면에서 확인을 부탁할 수 있어요" /> : null}
          </ul>
        </section>
      ) : null}
      <section className={s.section}>
        <h2>바로 하기</h2>
        <div className={s.acts}><Link href={`${base}/notices/new`} className={ui.btn}>부원에게 공지 보내기</Link><Link href={`${base}/events/new`} className={ui.btn}>행사 만들기</Link><Link href={`${base}/polls/new`} className={ui.btn}>투표 만들기</Link></div>
      </section>
      <nav className={`${s.section} ${s.menu}`} aria-label="동아리 관리 메뉴">
        <h2>메뉴</h2>
        <ul className={`${s.rows} ${s.two}`}>{menu.map(({ path, icon, label, about }) => <Row key={path} href={`${base}/${path}`} title={label} about={about} lead={<Icon name={icon} />} />)}</ul>
      </nav>
    </div>
  );
}
