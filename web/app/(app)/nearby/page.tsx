"use client";

import Link from "next/link";
import { useRouter, useSearchParams } from "next/navigation";
import { Suspense, useCallback, useEffect, useMemo, useState, type ReactNode } from "react";
import { BackLink } from "@/components/BackLink";
import { Button } from "@/components/Button";
import { Chip } from "@/components/Chip";
import c from "@/components/community/community.module.css";
import { Icon } from "@/components/Icon";
import { DealList } from "@/components/shop/DealList";
import { HAS_MAP, KakaoMap } from "@/components/shop/KakaoMap";
import { DealRow, ShopRow } from "@/components/shop/Rows";
import s from "@/components/shop/shop.module.css";
import { Split, useWide } from "@/components/shop/Split";
import { Skeleton, THREE, Waiting } from "@/components/Skeleton";
import { SectionFailed } from "@/components/state/AppStates";
import { getShopAreas, getShopDeals, getShopPins, getShops, type Paged, type Shop, type ShopArea, type ShopFilter, type ShopSpot } from "@/lib/api";
import { attempt, reasonOf } from "@/lib/community";
import { isBar, KINDS, NEARBY, pinsOf } from "@/lib/shop";
import { useLoad } from "@/lib/useLoad";

const RowsSkeleton = () => <Waiting><ul className={s.rows}>{THREE.map((i) => <li key={i}><div className={s.deal}><Skeleton w="104px" h="104px" radius="16" /><span><small><Skeleton w="5em" /></small><b><Skeleton w="7em" /></b><strong><Skeleton w="9em" /></strong></span></div></li>)}</ul></Waiting>;

/** 찾는 칸. 적고 잠깐 멈추면 찾는다 */
function Find({ value, label, onChange }: { value: string; label: string; onChange: (value: string) => void }) {
  const [text, setText] = useState(value);
  useEffect(() => {
    if (text.trim() === value) return;
    const id = setTimeout(() => onChange(text.trim()), 250);
    return () => clearTimeout(id);
  }, [text, value, onChange]);
  return <div className={s.find}><Icon name="search" size={22} /><input type="search" aria-label={label} placeholder={label} maxLength={40} value={text} onChange={(e) => setText(e.target.value)} /></div>;
}

type Query = { show: (change: Record<string, string | null>) => void; get: (key: string) => string | null; areas: ShopArea[]; head: ReactNode };
const plain = (text: string) => text.replaceAll(" ", "").toLowerCase();

/** 제휴 매장 모아 보기. 제휴는 많지 않아 한 번에 받아 화면에서 거른다 */
function Deals({ show, get, areas, head }: Query) {
  const { value: deals, error, retry } = useLoad(getShopDeals), router = useRouter(), wide = useWide(), [mapped, setMapped] = useState(false), [selected, setSelected] = useState<string | null>(null);
  const area = areas.find((it) => it.id === get("area")), query = get("q") ?? "";
  const found = useMemo(() => (deals ?? []).filter((it) => (!area || it.shop?.areaId === area.id) && plain(it.name).includes(plain(query))), [deals, area, query]);
  const count = found.filter((it) => !it.ended && it.shop && !isBar(it)).length, pins = useMemo(() => pinsOf(found.flatMap((it) => (it.ended || isBar(it) || !it.shop ? [] : [it.shop]))), [found]), chosen = found.find((it) => it.shop?.id === selected && !it.ended);
  const search = useCallback((q: string) => show({ q }), [show]);
  return (
    <Split map={{ pins, fit: true, onSelect: (id) => router.push(`${NEARBY}/${id}`) }}>
      {head}
      <Find value={query} label="매장 이름으로 찾기" onChange={search} />
      <div className={c.chips} role="group" aria-label="구역 고르기"><Chip selected={!area} onClick={() => show({ area: null })}>전체</Chip>{areas.map((it) => <Chip key={it.id} selected={it.id === area?.id} onClick={() => show({ area: it.id })}>{it.name}</Chip>)}</div>
      {error ? <SectionFailed className={s.none} message={`제휴를 불러오지 못했어요. ${error}`} onRetry={retry} /> : !deals ? <RowsSkeleton /> : (
        <>
          <div className={s.count}><b role="status">{area?.name ?? "전체"} {count}곳</b>{HAS_MAP && !wide ? <button type="button" aria-expanded={mapped} onClick={() => { setMapped(!mapped); setSelected(null); }}><Icon name="pin" size={18} />{mapped ? "지도 접기" : "지도에서 보기"}</button> : null}</div>
          {mapped && !wide ? <><KakaoMap pins={pins} fit selected={selected} onSelect={setSelected} className={s.inline} />{chosen ? <div className={s.chosen}><DealRow deal={chosen} /></div> : null}</> : null}
          <DealList deals={found} empty={deals.length ? "맞는 매장을 찾지 못했어요. 다른 이름으로 찾거나 구역을 바꿔 보세요." : "학생회가 매장과 맺은 제휴를 올리면 여기에서 볼 수 있어요."} />
        </>
      )}
    </Split>
  );
}

/** 거른 가게의 목록. 조건이 바뀌면 key로 새로 그린다 */
function Shops({ filter, onBars }: { filter: ShopFilter; onBars: () => void }) {
  const [found, setFound] = useState<Paged<Shop> | null>(null), [error, setError] = useState(""), [loading, setLoading] = useState(false);
  useEffect(() => {
    let alive = true;
    getShops(filter).then((page) => { if (alive) setFound(page); }, (err) => { if (alive) setError(reasonOf(err)); });
    return () => { alive = false; };
  }, [filter]);
  async function more() {
    setLoading(true);
    await attempt(async () => {
      const next = await getShops(filter, found!.page.number + 1);
      setFound((now) => ({ ...next, content: [...now!.content, ...next.content.filter((it) => !now!.content.some((old) => old.id === it.id))] }));
    });
    setLoading(false);
  }
  if (error) return <SectionFailed className={s.none} message={`가게를 불러오지 못했어요. ${error}`} />;
  if (!found) return <RowsSkeleton />;
  return (
    <>
      <div className={s.count}><b role="status">{found.page.totalElements.toLocaleString("ko-KR")}곳</b></div>
      {found.content.length ? <ul className={s.rows}>{found.content.map((it) => <li key={it.id}><ShopRow shop={it} /></li>)}</ul> : <p className={s.none}>{filter.openNow ? "여는 시간을 아는 가게 가운데 지금 연 곳이 없어요." : "조건에 맞는 가게가 없어요. 고른 것을 줄이면 더 볼 수 있어요."}</p>}
      {found.page.number + 1 < found.page.totalPages ? <div className={s.loadMore}><Button disabled={loading} onClick={() => void more()}>가게 더 보기</Button></div> : null}
      {filter.kind ? null : <button type="button" className={s.more} onClick={onBars}><Icon name="beer" />{filter.query ? "술집에서도 찾기" : "술집은 따로 볼 수 있어요"}<Icon name="next" size={20} /></button>}
    </>
  );
}

function Places({ show, get, areas, head }: Query) {
  const router = useRouter(), wide = useWide(), kind = KINDS.find((it) => it.value === get("kind"))?.value, area = areas.find((it) => it.id === get("area"))?.id, query = get("q") ?? "", dealOnly = get("deal") === "1", openNow = get("open") === "1";
  const filter = useMemo<ShopFilter>(() => ({ query, areaId: area, kind, dealOnly, openNow }), [query, area, kind, dealOnly, openNow]);
  const [spot, setSpot] = useState<ShopSpot | null>(null), [near, setNear] = useState<Shop[]>([]), [selected, setSelected] = useState<string | null>(null), chosen = near.find((it) => it.id === selected);
  useEffect(() => {
    if (!spot) return;
    let alive = true;
    // 핀을 받지 못해도 목록은 그대로 볼 수 있어 알리지 않는다
    getShopPins(filter, spot).then((shops) => { if (alive) setNear(shops); }, () => {});
    return () => { alive = false; };
  }, [filter, spot]);
  const pins = useMemo(() => pinsOf(near), [near]), search = useCallback((q: string) => show({ q }), [show]);
  const toggle = (name: string, on: boolean) => show({ [name]: on ? null : "1" });
  return (
    <Split map={{ pins, onMove: setSpot, onSelect: (id) => router.push(`${NEARBY}/${id}`) }}>
      {head}
      <Find value={query} label="가게 이름으로 찾기" onChange={search} />
      <div className={c.chips} role="group" aria-label="가게 거르기">
        <Chip selected={dealOnly} onClick={() => toggle("deal", dealOnly)}>제휴만</Chip>
        <Chip selected={openNow} onClick={() => toggle("open", openNow)}>지금 여는 곳</Chip>
        {KINDS.map((it) => <Chip key={it.value} selected={it.value === kind} onClick={() => show({ kind: it.value === kind ? null : it.value })}>{it.label}</Chip>)}
        {areas.map((it) => <Chip key={it.id} selected={it.id === area} onClick={() => show({ area: it.id === area ? null : it.id })}>{it.name}</Chip>)}
      </div>
      {HAS_MAP && !wide ? <><KakaoMap pins={pins} selected={selected} onSelect={setSelected} onMove={setSpot} className={s.inline} />{chosen ? <div className={s.chosen}><ShopRow shop={chosen} /></div> : null}</> : null}
      <Shops key={JSON.stringify(filter)} filter={filter} onBars={() => show({ kind: "BAR" })} />
    </Split>
  );
}

function Nearby() {
  const params = useSearchParams(), router = useRouter(), { value: areas = [] } = useLoad(getShopAreas), places = params.get("tab") === "map", now = params.toString();
  const show = useCallback((change: Record<string, string | null>) => {
    const to = new URLSearchParams(now);
    Object.entries(change).forEach(([key, value]) => (value ? to.set(key, value) : to.delete(key)));
    router.replace(to.size ? `${NEARBY}?${to}` : NEARBY, { scroll: false });
  }, [now, router]);
  const head = (
    <>
      <BackLink className={`${c.back} hit`} />
      <header className={s.head}>
        <h1>학교 주변</h1>
        <Link href={`${NEARBY}/saved`} className={c.iconButton} aria-label="저장한 가게"><Icon name="bookmark" /></Link>
        <Link href={`${NEARBY}/new`} className={c.write}><Icon name="plus" size={20} />추천하기</Link>
      </header>
      <div className={c.tabs} role="group" aria-label="볼 것 고르기">
        <button type="button" aria-pressed={!places} onClick={() => router.replace(NEARBY, { scroll: false })}>제휴 매장</button>
        <button type="button" aria-pressed={places} onClick={() => router.replace(`${NEARBY}?tab=map`, { scroll: false })}>{HAS_MAP ? "맛집과 지도" : "맛집"}</button>
      </div>
    </>
  );
  const query: Query = { show, get: (key) => params.get(key), areas, head };
  return places ? <Places key="places" {...query} /> : <Deals key="deals" {...query} />;
}

/** 학교 주변의 제휴 매장과 맛집. 고른 것을 주소에 두어 가게를 보고 뒤로 오면 그대로다 */
export default function NearbyPage() {
  return <Suspense><Nearby /></Suspense>;
}
