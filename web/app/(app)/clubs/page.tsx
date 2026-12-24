"use client";

import Link from "next/link";
import type { ClubSummary } from "@/lib/api";
import { byRecruit, DIVISIONS, recruitLabel } from "@/lib/club";
import { ClubRow, ClubsFailed, ClubsWaiting } from "./ClubRow";
import s from "./clubs.module.css";
import { useClubs } from "./useClubs";

/** 분과와 동아리 수. 누르면 찾기가 그 분과를 고른 채 열린다. */
function Browse({ clubs }: { clubs: ClubSummary[] }) {
  const divisions = DIVISIONS.map((it) => ({ ...it, count: clubs.filter((club) => club.division === it.value).length })).filter((it) => it.count);
  return (
    <section className={s.section}>
      <h2>분과로 둘러보기</h2>
      <ul className={`${s.rows} ${s.cols}`}>
        {divisions.map((it) => <li key={it.value}><Link href={`/clubs/find?d=${it.value}`} className={s.browse}><strong>{it.label}</strong><small>{it.count}곳</small></Link></li>)}
      </ul>
    </section>
  );
}

function Recruits({ clubs, saved, save, today }: Omit<ReturnType<typeof useClubs>, "clubs"> & { clubs: ClubSummary[] }) {
  const { dated, anytime, upcoming } = byRecruit(clubs);
  const mine = saved.map((id) => clubs.find((it) => it.id === id)).filter((it) => it !== undefined);
  const row = (club: ClubSummary) => <ClubRow key={club.id} club={club} saved={saved.includes(club.id)} save={save} today={today} />;
  // 마감이 있는 모집이 있을 때만 넓은 화면을 두 칸으로 나눈다
  const split = dated.length > 0 && upcoming.length + mine.length > 0;
  return (
    <div className={s.home} data-split={split || undefined}>
      {dated.length ? <section className={s.section}><h2>지금 모집해요 <small>{dated.length}</small></h2><ul className={`${s.rows} ${s.featured}`}>{dated.map(row)}</ul></section> : null}
      {anytime.length ? <section className={s.section}><h2>언제든 지원할 수 있어요 <small>{anytime.length}</small></h2><ul className={`${s.rows} ${s.cols}`}>{anytime.map(row)}</ul></section> : null}
      {split || upcoming.length ? (
        <div className={s.side}>
          {upcoming.length ? <section className={s.section}><h2>곧 모집을 시작해요 <small>{upcoming.length}</small></h2><ul className={`${s.rows} ${s.cols}`}>{upcoming.map(row)}</ul></section> : null}
          {split && mine.length ? (
            <section className={`${s.section} ${s.saved}`}>
              <h2>저장한 동아리 <small>{mine.length}</small></h2>
              <ul className={`${s.rows} ${s.cols}`}>{mine.map((it) => <li key={it.id}><Link href={`/clubs/${it.id}`} className={s.club}><span><strong>{it.name}</strong><small>{it.recruit ? recruitLabel(it.recruit, today) : it.activity}</small></span></Link></li>)}</ul>
            </section>
          ) : null}
        </div>
      ) : null}
      {dated.length + anytime.length + upcoming.length ? null : <p className={s.quiet}>모집이 시작되면 여기에 모아 드려요</p>}
      <Browse clubs={clubs} />
    </div>
  );
}

export default function ClubsHomePage() {
  const found = useClubs();
  return (
    <div className={`${s.page} ${s.wide}`}>
      <h1 className={s.title}>동아리 모집</h1>
      {found.error ? <ClubsFailed reason={found.error} /> : !found.clubs ? <ClubsWaiting /> : <Recruits {...found} clubs={found.clubs} />}
    </div>
  );
}
