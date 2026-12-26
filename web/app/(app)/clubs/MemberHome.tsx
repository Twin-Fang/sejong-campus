import Link from "next/link";
import { useCallback, type ReactNode } from "react";
import { SectionFailed } from "@/components/state/AppStates";
import { getClubHome } from "@/lib/api";
import { taskRow } from "@/lib/club";
import { useLoad } from "@/lib/useLoad";
import s from "./clubs.module.css";
import { MemberLinks } from "./MemberLinks";
import { EventRow, NoticeRow, PollRow, Row } from "./Rows";

const MAX = 3;

const Part = ({ title, count, href, children }: { title: string; count?: string; href?: string; children: ReactNode[] }) => children.length ? (
  <section className={s.section}>
    <h2>{title} {count ? <small>{count}</small> : null}</h2>
    <ul className={s.rows}>{children}</ul>
    {href ? <p className={s.note}><Link href={href}>모두 보기</Link></p> : null}
  </section>
) : null;

/** 동아리 소개의 위쪽에서 부원에게 보이는 것: 할 일, 공지, 다가오는 행사, 진행 중인 투표 */
export function MemberHome({ clubId, managed }: { clubId: string; managed: boolean }) {
  const { value: home, error, retry } = useLoad(useCallback(() => getClubHome(clubId), [clubId])), base = `/clubs/${clubId}`;
  return (
    <>
      <MemberLinks clubId={clubId} managed={managed} />
      {error ? <SectionFailed message={`동아리 소식을 불러오지 못했어요. ${error}`} onRetry={retry} /> : null}
      {home ? (
        <>
          <Part title="내가 할 일" count={String(home.tasks.length)}>{home.tasks.map((it) => { const { title, about, href } = taskRow(clubId, it); return <Row key={href} href={href} title={title} state={about} todo />; })}</Part>
          <Part title="공지" count={home.unreadNotices ? `새 공지 ${home.unreadNotices}` : undefined} href={`${base}/notices`}>{home.notices.map((it) => <NoticeRow key={it.id} clubId={clubId} notice={it} />)}</Part>
          <Part title="다가오는 행사" href={`${base}/events`}>{home.events.slice(0, MAX).map((it) => <EventRow key={it.id} clubId={clubId} event={it} />)}</Part>
          <Part title="진행 중인 투표" href={`${base}/polls`}>{home.polls.slice(0, MAX).map((it) => <PollRow key={it.id} clubId={clubId} poll={it} />)}</Part>
        </>
      ) : null}
    </>
  );
}
