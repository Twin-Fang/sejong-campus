"use client";

import Link from "next/link";
import { useRouter, useSearchParams } from "next/navigation";
import { Suspense, useCallback, useEffect, useRef, useState } from "react";
import { BackLink } from "@/components/BackLink";
import { Button } from "@/components/Button";
import { Chip } from "@/components/Chip";
import c from "@/components/community/community.module.css";
import { GatherList } from "@/components/gather/GatherList";
import { RowsSkeleton, TaxiRow } from "@/components/gather/GatherRow";
import s from "@/components/gather/gather.module.css";
import { Icon } from "@/components/Icon";
import t from "@/components/market/trade.module.css";
import { SectionFailed } from "@/components/state/AppStates";
import ui from "@/components/ui.module.css";
import { getTaxis, getTaxiPlaces, type Gathering, type GatherType } from "@/lib/api";
import { GATHER, kindOf, KINDS, MEETING, OTHERS } from "@/lib/gather";
import { useLoad } from "@/lib/useLoad";
import { ACTIVITY } from "../service";

const loadPlaces = () => getTaxiPlaces().then((places) => places.filter((it) => !it.campus));
const kilometers = (meters: number) => `${(meters / 1000).toFixed(1)}km`;
const writeHref = (type?: GatherType) => (type ? `${GATHER}/write?type=${type}` : `${GATHER}/write`);

function Blank({ type, query, onReset }: { type?: GatherType; query: string; onReset: () => void }) {
  const kind = type ? kindOf(type) : null;
  return (
    <div className={t.blank}>
      <Icon name={query ? "search" : kind?.icon ?? "people"} size={40} />
      <h2>{query ? "맞는 글을 찾지 못했어요" : kind?.first ?? "같이 하고 싶은 일을 올려 보세요"}</h2>
      <p>{query ? "다른 낱말로 찾거나 새로 올라온 글을 둘러보세요." : "글을 올리면 같이할 사람이 여기에서 찾아올 수 있어요."}</p>
      {query ? <Button onClick={onReset}>모두 보기</Button> : null}
    </div>
  );
}

/** 가는 곳을 골랐을 때. 같은 곳을 먼저, 가까운 곳을 그다음에 보인다 */
function TaxisTo({ to }: { to: string }) {
  const { value, error, retry } = useLoad(useCallback(() => getTaxis(to), [to]));
  if (error) return <SectionFailed className={c.none} message={`택시를 불러오지 못했어요. ${error}`} onRetry={retry} />;
  if (!value) return <RowsSkeleton />;
  return (
    <div className={s.columns}>
      <section><h2>같은 곳으로 가요</h2>{value.same.length ? <ul className={s.rows}>{value.same.map((it) => <li key={it.id}><TaxiRow item={it} /></li>)}</ul> : <p className={t.empty}>{to}에 가는 택시를 먼저 올려 보세요.</p>}</section>
      {value.nearby.length ? <section><h2>가까운 곳으로 가요</h2><ul className={s.rows}>{value.nearby.map(({ item, distanceMeters }) => <li key={item.id}><TaxiRow item={item} place distance={`${to}에서 약 ${kilometers(distanceMeters)}`} /></li>)}</ul></section> : null}
    </div>
  );
}

/** 가는 곳을 고르기 전에는 도착마다 묶는다. 서버가 떠나는 시각 순서로 준다 */
function TaxiGroups({ items }: { items: Gathering[] }) {
  const places = [...new Set(items.map((it) => it.destination!))];
  return <div className={s.columns}>{places.map((place) => <section key={place}><h2>{place}</h2><ul className={s.rows}>{items.filter((it) => it.destination === place).map((it) => <li key={it.id}><TaxiRow item={it} /></li>)}</ul></section>)}</div>;
}

type Shown = { type?: GatherType; query: string; to: string };

function Gather() {
  const params = useSearchParams(), router = useRouter(), places = useLoad(loadPlaces), [looking, setLooking] = useState(false);
  const type = KINDS.find((it) => it.value === params.get("type"))?.value, now: Shown = { type, query: params.get("q") ?? "", to: type === "TAXI" ? params.get("to") ?? "" : "" };
  function show(change: Partial<Shown>) {
    const next = { ...now, ...change }, to = new URLSearchParams();
    if (next.type) to.set("type", next.type);
    if (next.query) to.set("q", next.query);
    if (next.to) to.set("to", next.to);
    router.replace(to.size ? `${GATHER}?${to}` : GATHER, { scroll: false });
  }
  function search(e: React.FormEvent<HTMLFormElement>) {
    e.preventDefault();
    show({ query: String(new FormData(e.currentTarget).get("q")).trim(), to: "" });
  }
  // 휴대폰에서는 고른 종류가 화면 밖에 있을 수 있다
  const tabs = useRef<HTMLDivElement>(null);
  useEffect(() => {
    const row = tabs.current, chosen = row?.querySelector<HTMLElement>("[aria-pressed=true]");
    if (row && chosen) row.scrollLeft = chosen.offsetLeft - (row.clientWidth - chosen.offsetWidth) / 2;
  }, [type]);
  const reset = () => show({ query: "", to: "" }), searching = looking || !!now.query;
  return (
    <div className={`${t.page} ${s.page}`}>
      <BackLink className={`${c.back} hit`} home="/community" />
      <header className={s.head}>
        <h1>같이 하기</h1>
        <button type="button" className={c.iconButton} aria-label="검색" aria-expanded={searching} onClick={() => { setLooking(!searching); if (now.query) show({ query: "" }); }}><Icon name="search" /></button>
        <Link href={`${ACTIVITY}?tab=gather`} className={ui.btn}>내 활동</Link>
        <Link href={writeHref(type)} className={`${ui.btn} ${ui.main} ${s.add}`}><Icon name="plus" size={20} />글 올리기</Link>
      </header>
      {searching ? (
        <form key={now.query} className={t.search} role="search" onSubmit={search}>
          <button type="submit" aria-label="검색하기"><Icon name="search" size={22} /></button>
          <input name="q" type="search" autoFocus={looking} maxLength={100} defaultValue={now.query} aria-label="찾을 제목, 곳, 과목" placeholder="제목, 만나는 곳, 과목으로 찾아보세요" />
        </form>
      ) : null}
      <div ref={tabs} className={s.tabs} role="group" aria-label="종류 고르기">
        <button type="button" aria-pressed={!type} onClick={() => show({ type: undefined, to: "" })}>전체</button>
        {KINDS.map((it) => <button key={it.value} type="button" aria-pressed={it.value === type} onClick={() => show({ type: it.value, to: "" })}>{it.label}</button>)}
      </div>
      {type === "TAXI" && !now.query ? (
        <div className={s.places} role="group" aria-label="가는 곳 고르기">
          <b>어디로 가요?</b>
          {places.value?.map((it) => <Chip key={it.name} selected={it.name === now.to} onClick={() => show({ to: it.name === now.to ? "" : it.name })}>{it.name}</Chip>)}
          {places.error ? <SectionFailed message={`가는 곳을 불러오지 못했어요. ${places.error}`} onRetry={places.retry} /> : null}
        </div>
      ) : null}
      {type && now.to ? <TaxisTo key={now.to} to={now.to} />
        : type || now.query ? (
          <GatherList key={`${type} ${now.query}`} types={type ? [type] : [...MEETING, ...OTHERS]} query={now.query} soonFirst={!!type && !!kindOf(type).meeting} empty={<Blank type={type} query={now.query} onReset={reset} />}>
            {type === "TAXI" ? (items) => <TaxiGroups items={items} /> : undefined}
          </GatherList>
        ) : (
          <div className={s.columns}>
            <section><h2>곧 만나요</h2><GatherList types={MEETING} query="" soonFirst empty={<p className={t.empty}>오늘 같이 먹거나 탈 사람을 모아 보세요.</p>} /></section>
            <section><h2>새로 올라왔어요</h2><GatherList types={OTHERS} query="" soonFirst={false} empty={<p className={t.empty}>프로젝트나 스터디를 같이할 사람을 모아 보세요.</p>} /></section>
          </div>
        )}
    </div>
  );
}

// 고른 종류와 가는 곳, 찾는 말을 주소에 두어, 글을 보고 뒤로 오면 보던 목록이 그대로다
export default function GatherPage() {
  return <Suspense><Gather /></Suspense>;
}
