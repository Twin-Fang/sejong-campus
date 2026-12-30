import Link from "next/link";
import { useCallback } from "react";
import { Icon, type IconName } from "@/components/Icon";
import { SectionFailed } from "@/components/state/AppStates";
import { getClubHome } from "@/lib/api";
import { taskRow } from "@/lib/club";
import { useLoad } from "@/lib/useLoad";
import s from "./clubs.module.css";
import r from "./recruit.module.css";
import { EventRow, NoticeRow, PollRow, Row } from "./Rows";

const MAX = 3;
const PLACES: { path: string; icon: IconName; label: string }[] = [
  { path: "notices", icon: "bell", label: "공지" }, { path: "events", icon: "calendar", label: "행사" }, { path: "polls", icon: "bars", label: "투표" }, { path: "rooms", icon: "chat", label: "채팅방" }, { path: "members", icon: "people", label: "부원" },
];

/** 동아리 소개의 위쪽에서 부원에게 보이는 것: 메뉴, 할 일, 새 소식 */
export function MemberHome({ clubId }: { clubId: string }) {
  const { value: home, error, retry } = useLoad(useCallback(() => getClubHome(clubId), [clubId])), base = `/clubs/${clubId}`;
  return (
    <>
      <nav className={r.quick} aria-label="동아리 메뉴">
        {PLACES.map(({ path, icon, label }) => <Link key={path} href={`${base}/${path}`} className="hit"><Icon name={icon} />{label}{path === "notices" && home?.unreadNotices ? <b aria-label={`새 공지 ${home.unreadNotices}개`}>{home.unreadNotices}</b> : null}</Link>)}
      </nav>
      {error ? <SectionFailed message={`동아리 소식을 불러오지 못했어요. ${error}`} onRetry={retry} /> : null}
      {home?.tasks.length ? <section className={s.section}><h2>내가 할 일 <small>{home.tasks.length}</small></h2><ul className={s.rows}>{home.tasks.map((it) => { const { title, about, href } = taskRow(clubId, it); return <Row key={href} href={href} title={title} state={about} todo />; })}</ul></section> : null}
      {home && home.notices.length + home.events.length + home.polls.length ? (
        <section className={s.section}>
          <h2>새 소식</h2>
          <ul className={s.rows}>
            {home.notices.map((it) => <NoticeRow key={it.id} clubId={clubId} notice={it} kind />)}
            {home.events.slice(0, MAX).map((it) => <EventRow key={it.id} clubId={clubId} event={it} kind />)}
            {home.polls.slice(0, MAX).map((it) => <PollRow key={it.id} clubId={clubId} poll={it} kind />)}
          </ul>
        </section>
      ) : null}
      <section className={s.section}><ul className={s.rows}><Row href={`${base}/roster/me`} title="내 명부" about="학교 명부에 올라간 내 정보를 봐요" /></ul></section>
    </>
  );
}
