"use client";

import { useSearchParams } from "next/navigation";
import { Suspense, useState } from "react";
import { Chip } from "@/components/Chip";
import c from "@/components/community/community.module.css";
import { byRecruit, DIVISIONS } from "@/lib/club";
import { searchMatcher } from "@/lib/searchText";
import { ClubRow, ClubsFailed, ClubsWaiting } from "../ClubRow";
import s from "../clubs.module.css";
import { useClubs } from "../useClubs";

const KIND_TABS = [
  { value: "all", label: "전체", kinds: ["CENTRAL", "CERTIFIED", "PROVISIONAL", "SMALL_GROUP"] }, { value: "central", label: "중앙", kinds: ["CENTRAL"] },
  { value: "certified", label: "정인준·가인준", kinds: ["CERTIFIED", "PROVISIONAL"] }, { value: "small", label: "소모임", kinds: ["SMALL_GROUP"] },
];

function Find() {
  const params = useSearchParams(), { clubs, saved, save, error, today } = useClubs();
  const asked = params.get("q") ?? "", [last, setLast] = useState(asked), [query, setQuery] = useState(asked);
  // 찾기 탭을 다시 눌러 조건이 없는 주소가 되면 입력칸도 비운다
  if (asked !== last) {
    setLast(asked);
    if (!asked) setQuery("");
  }
  const division = DIVISIONS.find((it) => it.value === params.get("d"))?.value, kind = KIND_TABS.find((it) => it.value === params.get("k")) ?? KIND_TABS[0];
  // 고른 조건을 주소에 두어, 소개를 보고 뒤로 오면 보던 목록이 그대로다
  function show(next: { d?: string; k?: string; q?: string }) {
    const to = new URLSearchParams(Object.entries({ d: division, k: kind.value, q: query, ...next }).filter((it): it is [string, string] => !!it[1] && it[1] !== "all"));
    history.replaceState(null, "", to.size ? `/clubs/find?${to}` : "/clubs/find");
  }
  const matches = searchMatcher(query);
  const shown = clubs?.filter((it) => (!division || it.division === division) && kind.kinds.includes(it.kind) && matches(it.name, it.activity, it.summary ?? ""));
  const { dated, anytime, upcoming, others } = byRecruit(shown ?? []), list = [...dated, ...anytime, ...upcoming, ...others];
  return (
    <div className={`${s.page} ${s.wide}`}>
      <h1 className={s.title}>동아리 찾기</h1>
      <div className={s.find}>
        <div className={c.search}><input type="search" aria-label="동아리 검색" placeholder="동아리 이름이나 하는 일" value={query} onChange={(e) => { setQuery(e.target.value); show({ q: e.target.value }); }} /></div>
        <div className={s.filters}>
          <p aria-hidden="true">구분</p>
          <div className={s.kinds} role="group" aria-label="구분 고르기">
            {KIND_TABS.map((it) => <button key={it.value} type="button" aria-pressed={it === kind} onClick={() => show({ k: it.value })}>{it.label}</button>)}
          </div>
          <p aria-hidden="true">분과</p>
          <div className={c.chips} role="group" aria-label="분과 고르기">
            <Chip selected={!division} onClick={() => show({ d: undefined })}>전체</Chip>
            {DIVISIONS.map((it) => <Chip key={it.value} selected={it.value === division} onClick={() => show({ d: it.value })}>{it.label}</Chip>)}
          </div>
        </div>
        <div>
          {error ? <ClubsFailed reason={error} />
            : !shown ? <ClubsWaiting />
            : !list.length ? <p className={c.none}>맞는 동아리를 찾지 못했어요. 다른 낱말로 찾거나 분과를 바꿔 보세요.</p>
            : <section className={s.section}><h2>모든 동아리 <small>{list.length}</small></h2><ul className={`${s.rows} ${s.cols}`}>{list.map((club) => <ClubRow key={club.id} club={club} saved={saved.includes(club.id)} save={save} today={today} />)}</ul></section>}
        </div>
      </div>
    </div>
  );
}

export default function FindClubsPage() {
  return <Suspense><Find /></Suspense>;
}
