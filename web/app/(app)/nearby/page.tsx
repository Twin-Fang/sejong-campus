"use client";

import Link from "next/link";
import { useRouter, useSearchParams } from "next/navigation";
import { Suspense, useCallback, useMemo } from "react";
import { BackLink } from "@/components/BackLink";
import { Chip } from "@/components/Chip";
import c from "@/components/community/community.module.css";
import { Icon } from "@/components/Icon";
import { DealList } from "@/components/shop/DealList";
import { PagedRows, RowsSkeleton } from "@/components/shop/PagedRows";
import { RequestRow, ShopRow } from "@/components/shop/Rows";
import s from "@/components/shop/shop.module.css";
import { Split } from "@/components/shop/Split";
import { SectionFailed } from "@/components/state/AppStates";
import ui from "@/components/ui.module.css";
import { getMyEndedShopRequests, getShopAreas, getShopDeals, getShopRequests, getShops, type ShopFilter } from "@/lib/api";
import { useMe } from "@/lib/me";
import { KINDS, NEARBY } from "@/lib/shop";
import { useLoad } from "@/lib/useLoad";

/** 처음에는 거의 비어 있어, 비었을 때 추천하는 길을 보인다 */
const Empty = ({ filtered, title, desc }: { filtered: boolean; title: string; desc: string }) => filtered ? <p className={s.none}>조건에 맞는 가게가 없어요. 고른 것을 줄이면 더 볼 수 있어요.</p> : (
  <div className={s.first}><Icon name="pin" size={48} /><h2>{title}</h2><p>{desc}</p><Link href={`${NEARBY}/new`} className={`${ui.btn} ${ui.danger}`}>가게 추천하기</Link></div>
);

/** 학생회가 매장과 맺은 제휴. 많지 않아 한 번에 받아 화면에서 거른다 */
function Deals({ filter: { areaId, kind } }: { filter: ShopFilter }) {
  const { value: deals, error, retry } = useLoad(getShopDeals), found = (deals ?? []).filter((it) => (!areaId || it.shop?.areaId === areaId) && (!kind || it.shop?.kind === kind));
  if (error) return <SectionFailed className={s.none} message={`제휴를 불러오지 못했어요. ${error}`} onRetry={retry} />;
  if (!deals) return <RowsSkeleton />;
  return <DealList key={kind} deals={found} bars={kind === "BAR"} empty={deals.length ? "맞는 매장을 찾지 못했어요. 구역이나 종류를 바꿔 보세요." : "학생회가 매장과 맺은 제휴를 올리면 여기에서 볼 수 있어요."} />;
}

/** 추천받는 중인 가게. 한 줄 평이 함께 보여 커뮤니티 이용에 동의한 학생만 본다 */
function Requests({ filter, filtered }: { filter: ShopFilter; filtered: boolean }) {
  const consented = useMe().communityConsented, { value: ended = [] } = useLoad(useCallback(() => (consented ? getMyEndedShopRequests() : Promise.resolve([])), [consented])), load = useCallback((page: number) => getShopRequests(filter, page), [filter]);
  if (!consented) return <p className={s.none}>커뮤니티 이용 규칙에 동의하면 다른 학생이 추천한 가게를 볼 수 있어요. <Link href={`${NEARBY}/new`}>규칙 보러 가기</Link></p>;
  return (
    <>
      <p className={s.hint}>24시간 안에 다른 학생의 추천을 정한 수만큼 받으면 추천 맛집으로 등록해요.</p>
      <PagedRows load={load} row={(it) => <RequestRow request={it} />} empty={<Empty filtered={filtered} title="추천을 기다리는 가게가 없어요" desc="좋아하는 가게를 추천하면 여기에서 다른 학생의 추천을 받아요." />} />
      {ended.length ? <section className={s.group}><h2>등록하지 못한 내 추천</h2><ul className={s.rows}>{ended.map((it) => <li key={it.id}><RequestRow request={it} /></li>)}</ul></section> : null}
    </>
  );
}

function Nearby() {
  const params = useSearchParams(), router = useRouter(), { value: areas = [] } = useLoad(getShopAreas), requests = params.get("tab") === "requests", deals = !requests && params.get("deals") === "1", now = params.toString();
  const kind = KINDS.find((it) => it.value === params.get("kind"))?.value, areaId = areas.find((it) => it.id === params.get("area"))?.id, filter = useMemo<ShopFilter>(() => ({ areaId, kind }), [areaId, kind]), filtered = !!areaId || !!kind;
  const show = (change: Record<string, string | null>) => {
    const to = new URLSearchParams(now);
    Object.entries(change).forEach(([key, value]) => (value ? to.set(key, value) : to.delete(key)));
    router.replace(to.size ? `${NEARBY}?${to}` : NEARBY, { scroll: false });
  };
  const load = useCallback((page: number) => getShops(filter, page), [filter]), key = JSON.stringify(filter);
  return (
    <Split pin={null}>
      <BackLink className={`${c.back} hit`} />
      <header className={s.head}>
        <h1>학교 주변</h1>
        <Link href={`${NEARBY}/saved`} className={c.iconButton} aria-label="저장한 가게"><Icon name="bookmark" /></Link>
        <Link href={`${NEARBY}/new`} className={c.write}><Icon name="plus" size={20} />추천하기</Link>
      </header>
      <div className={c.tabs} role="group" aria-label="볼 것 고르기">
        <button type="button" aria-pressed={!requests} onClick={() => show({ tab: null })}>추천 맛집</button>
        <button type="button" aria-pressed={requests} onClick={() => show({ tab: "requests", deals: null })}>추천받는 중</button>
      </div>
      <div className={c.chips} role="group" aria-label="가게 거르기">
        {requests ? null : <Chip selected={deals} onClick={() => show({ deals: deals ? null : "1" })}>제휴 매장 보기</Chip>}
        {KINDS.map((it) => <Chip key={it.value} selected={it.value === kind} onClick={() => show({ kind: it.value === kind ? null : it.value })}>{it.label}</Chip>)}
        {areas.map((it) => <Chip key={it.id} selected={it.id === areaId} onClick={() => show({ area: it.id === areaId ? null : it.id })}>{it.name}</Chip>)}
      </div>
      {deals ? <Deals filter={filter} /> : (
        <>
          {requests ? <Requests key={key} filter={filter} filtered={filtered} />
            : <PagedRows key={key} count load={load} row={(it) => <ShopRow shop={it} />} empty={<Empty filtered={filtered} title="처음으로 추천해 보세요" desc="가 본 가게를 추천하면 다른 학생의 추천을 받아 여기에 등록해요." />} />}
          {kind ? null : <button type="button" className={s.more} onClick={() => show({ kind: "BAR" })}><Icon name="beer" />술집은 따로 볼 수 있어요<Icon name="next" size={20} /></button>}
        </>
      )}
    </Split>
  );
}

/** 학교 주변의 추천 맛집과 추천받는 중인 가게. 제휴 매장은 켜야 보인다. 고른 것을 주소에 두어 가게를 보고 뒤로 오면 그대로다 */
export default function NearbyPage() {
  return <Suspense><Nearby /></Suspense>;
}
