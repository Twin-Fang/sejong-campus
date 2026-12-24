"use client";

import Link from "next/link";
import { useRouter, useSearchParams } from "next/navigation";
import { Suspense, useEffect, useState } from "react";
import { Button } from "@/components/Button";
import { Chip } from "@/components/Chip";
import { CommunityTabs } from "@/components/community/CommunityTabs";
import c from "@/components/community/community.module.css";
import { SaveButton } from "@/components/SaveButton";
import { Skeleton, THREE } from "@/components/Skeleton";
import { changeClubSave, getClubs, getMyClubs, type ClubSummary } from "@/lib/api";
import { DIVISIONS, recruitLabel, seoulToday } from "@/lib/club";
import { reasonOf } from "@/lib/community";
import { useMaybeMe } from "@/lib/me";
import { daysLeft } from "@/lib/notice";
import { ClubLogo } from "./ClubLogo";
import s from "./clubs.module.css";

const KIND_TABS = [
  { value: "all", label: "전체", kinds: ["CENTRAL", "CERTIFIED", "PROVISIONAL", "SMALL_GROUP"] }, { value: "central", label: "중앙", kinds: ["CENTRAL"] },
  { value: "certified", label: "정인준·가인준", kinds: ["CERTIFIED", "PROVISIONAL"] }, { value: "small", label: "소모임", kinds: ["SMALL_GROUP"] },
];
const byDate = (pick: (club: ClubSummary) => string) => (a: ClubSummary, b: ClubSummary) => pick(a).localeCompare(pick(b));

function ClubRow({ club, saved, today }: { club: ClubSummary; saved: boolean; today: string }) {
  const { recruit } = club, soon = recruit?.status === "OPEN" && recruit.endsOn && daysLeft(recruit.endsOn, today) <= 3;
  return (
    <li>
      <Link href={`/clubs/${club.id}`} className={s.club}>
        <ClubLogo name={club.name} logo={club.logo} />
        <span>
          <strong>{club.name}</strong>
          <small>{[club.activity, club.room].filter(Boolean).join(" · ")}</small>
          {recruit && (recruit.endsOn || recruit.status === "UPCOMING") ? <em className={soon ? s.hot : undefined}>{recruitLabel(recruit, today)}</em> : null}
        </span>
      </Link>
      <SaveButton documentId={club.id} initial={saved} change={changeClubSave} />
    </li>
  );
}

function Clubs() {
  const params = useSearchParams(), router = useRouter(), me = useMaybeMe(), signedIn = !!me;
  const [clubs, setClubs] = useState<ClubSummary[] | null>(null), [saved, setSaved] = useState<string[]>([]);
  const [error, setError] = useState(""), [query, setQuery] = useState(""), [today] = useState(seoulToday);
  const division = DIVISIONS.find((it) => it.value === params.get("d"))?.value, kind = KIND_TABS.find((it) => it.value === params.get("k")) ?? KIND_TABS[0];
  useEffect(() => {
    let alive = true;
    Promise.all([getClubs(), signedIn ? getMyClubs() : null]).then(([list, mine]) => {
      if (!alive) return;
      setSaved(mine?.saved ?? []);
      setClubs(list);
    }, (err) => { if (alive) setError(reasonOf(err)); });
    return () => { alive = false; };
  }, [signedIn]);
  function show(next: { d?: string; k?: string }) {
    const to = new URLSearchParams(Object.entries({ d: division, k: kind.value, ...next }).filter((it): it is [string, string] => !!it[1] && it[1] !== "all"));
    router.replace(to.size ? `/clubs?${to}` : "/clubs", { scroll: false });
  }
  const word = query.trim().toLowerCase();
  const shown = clubs?.filter((it) => (!division || it.division === division) && kind.kinds.includes(it.kind) && (!word || `${it.name} ${it.activity} ${it.summary ?? ""}`.toLowerCase().includes(word)));
  const open = shown?.filter((it) => it.recruit?.status === "OPEN") ?? [];
  const sections = shown ? [
    { title: "지금 모집해요", list: open.filter((it) => it.recruit!.endsOn).sort(byDate((it) => it.recruit!.endsOn!)) },
    { title: "언제든 지원할 수 있어요", list: open.filter((it) => !it.recruit!.endsOn) },
    { title: "곧 모집을 시작해요", list: shown.filter((it) => it.recruit?.status === "UPCOMING").sort(byDate((it) => it.recruit!.startsOn)) },
    { title: open.length ? "다른 동아리" : "모든 동아리", list: shown.filter((it) => !it.recruit) },
  ].filter((it) => it.list.length) : [];
  return (
    <div className={s.page}>
      <CommunityTabs current="/clubs" />
      <header className={c.head}>
        <h1>동아리</h1>
        <Link href="/clubs/mine" className={s.mineLink}>내 동아리</Link>
      </header>
      <div className={c.search}><input type="search" aria-label="동아리 검색" placeholder="동아리 이름이나 하는 일" value={query} onChange={(e) => setQuery(e.target.value)} /></div>
      <div className={c.chips} role="group" aria-label="분과 고르기">
        <Chip selected={!division} onClick={() => show({ d: undefined })}>전체</Chip>
        {DIVISIONS.map((it) => <Chip key={it.value} selected={it.value === division} onClick={() => show({ d: it.value })}>{it.label}</Chip>)}
      </div>
      <div className={s.kinds} role="group" aria-label="구분 고르기">
        {KIND_TABS.map((it) => <button key={it.value} type="button" aria-pressed={it === kind} onClick={() => show({ k: it.value })}>{it.label}</button>)}
      </div>
      {error ? <div className={c.none}><p>동아리를 불러오지 못했어요. {error}</p><Button onClick={() => location.reload()}>다시 시도하기</Button></div>
        : !shown ? <ul className={s.rows} inert>{THREE.map((i) => <li key={i}><Skeleton w="100%" h="76px" /></li>)}</ul>
        : !sections.length ? <p className={c.none}>맞는 동아리를 찾지 못했어요. 다른 낱말로 찾거나 분과를 바꿔 보세요.</p>
        : sections.map((it) => (
          <section key={it.title} className={s.section}>
            <h2>{it.title} <small>{it.list.length}</small></h2>
            <ul className={s.rows}>{it.list.map((club) => <ClubRow key={club.id} club={club} saved={saved.includes(club.id)} today={today} />)}</ul>
          </section>
        ))}
    </div>
  );
}

// 고른 분과를 주소에 두어, 소개를 보고 뒤로 오면 보던 목록이 그대로다
export default function ClubsPage() {
  return <Suspense><Clubs /></Suspense>;
}
