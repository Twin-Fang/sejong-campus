"use client";

import Link from "next/link";
import { useRouter, useSearchParams } from "next/navigation";
import { Suspense, useEffect, useRef, useState } from "react";
import { Button } from "@/components/Button";
import { Chip } from "@/components/Chip";
import c from "@/components/community/community.module.css";
import { Icon } from "@/components/Icon";
import { ItemsSkeleton, MealDays, MixedRow, TypeItems } from "@/components/market/Items";
import s from "@/components/market/trade.module.css";
import { SimilarPosts, useSimilar } from "@/components/Similar";
import { SectionFailed } from "@/components/state/AppStates";
import { getMarketItems, getSimilarMarketItems, type ItemCategory, type MarketItem, type MarketType, type PageOf } from "@/lib/api";
import { attempt, reasonOf } from "@/lib/community";
import { ALL_TYPES, CATEGORIES, TYPES } from "@/lib/market";
import { isToday } from "@/lib/when";

const LIST_SIZE = 20;

/** 홈의 덩어리. 서버가 같이 먹기는 만날 시각이 가까운 것부터, 나머지는 새 글부터 준다 */
const SECTIONS: { type: MarketType; title: string; size: number; empty: string }[] = [
  { type: "USED_GOODS", title: "새로 올라온 물건", size: 6, empty: "안 쓰는 물건부터 올려 보세요." },
  { type: "MEAL", title: "오늘 같이 먹어요", size: 3, empty: "오늘 같이 먹을 사람을 구해 보세요." },
  { type: "GROUP_BUY", title: "같이 사면 싸요", size: 3, empty: "여럿이 나눌 물건을 올려 보세요." },
  { type: "ERRAND", title: "도움이 필요해요", size: 3, empty: "도움이 필요하면 부탁해 보세요." },
];

function HomeSections() {
  const [found, setFound] = useState<MarketItem[][] | null>(null), [error, setError] = useState("");
  useEffect(() => {
    let alive = true;
    Promise.all(SECTIONS.map((it) => getMarketItems({ types: [it.type] }, 0, it.size))).then((pages) => {
      if (alive) setFound(pages.map(({ content }, i) => SECTIONS[i].type === "MEAL" ? content.filter((it) => isToday(it.deadline!)) : content));
    }, (err) => { if (alive) setError(reasonOf(err)); });
    return () => { alive = false; };
  }, []);
  if (error) return <SectionFailed className={c.none} message={`글을 불러오지 못했어요. ${error}`} />;
  return (
    <div className={s.home}>
      {SECTIONS.map(({ type, title, empty }, i) => (
        <section key={type} data-type={type}>
          <h2>{title}<Link href={`/market?type=${type}`} aria-label={`${title} 모두 보기`}>모두 보기<Icon name="next" size={16} /></Link></h2>
          {!found ? <ItemsSkeleton type={type} /> : found[i].length ? <TypeItems type={type} items={found[i]} /> : <p className={s.empty}>{empty}</p>}
        </section>
      ))}
    </div>
  );
}

type Shown = { type?: MarketType; category?: ItemCategory; query: string; all: boolean };

/** 고른 종류나 찾는 말에 맞는 글. 바뀌면 key로 새로 그린다 */
function Results({ type, category, query, all, onAll, onReset }: Shown & { onAll: () => void; onReset: () => void }) {
  const [found, setFound] = useState<PageOf<MarketItem> | null>(null);
  const [error, setError] = useState(""), [pages, setPages] = useState(1), [loading, setLoading] = useState(false);
  const similar = useSimilar(query, (q) => getSimilarMarketItems({ types: type ? [type] : ALL_TYPES, category, query: q, onSaleOnly: !all }));
  useEffect(() => {
    let alive = true;
    getMarketItems({ types: type ? [type] : ALL_TYPES, category, query, onSaleOnly: !all }, 0, LIST_SIZE).then((page) => { if (alive) setFound(page); }, (err) => { if (alive) setError(reasonOf(err)); });
    return () => { alive = false; };
  }, [type, category, query, all]);
  async function more() {
    setLoading(true);
    await attempt(async () => {
      const next = await getMarketItems({ types: type ? [type] : ALL_TYPES, category, query, onSaleOnly: !all }, pages, LIST_SIZE);
      // 그사이 새 글이 올라오면 앞에서 본 글이 다음 쪽에 또 온다
      setFound((now) => ({ ...next, content: [...(now?.content ?? []), ...next.content.filter((it) => !now?.content.some((old) => old.id === it.id))] }));
      setPages(pages + 1);
    });
    setLoading(false);
  }
  if (error) return <SectionFailed className={c.none} message={`글을 불러오지 못했어요. ${error}`} />;
  if (!found || (!found.content.length && !similar)) return <ItemsSkeleton type={type} />;
  const items = found.content, showAll = all ? null : <Button variant="link" onClick={onAll}>마감된 글도 보기</Button>;
  if (!items.length && !similar?.length) {
    return (
      <div className={s.blank}>
        <Icon name={query ? "search" : "bag"} size={40} />
        <h2>{query ? "맞는 글을 찾지 못했어요" : "첫 글을 올려 보세요"}</h2>
        <p>{query ? "다른 낱말로 찾거나 새로 올라온 글을 둘러보세요." : "지금 받고 있는 글이 올라오면 여기에 보여요."}</p>
        <Button onClick={onReset}>새로 올라온 글 보기</Button>
        {showAll}
      </div>
    );
  }
  const listOf = (rows: MarketItem[]) => type ? <TypeItems type={type} items={rows} /> : <ul className={s.lines}>{rows.map((it) => <MixedRow key={it.id} item={it} />)}</ul>;
  return (
    <>
      {type === "MEAL" ? <MealDays items={items} /> : listOf(items)}
      {pages * LIST_SIZE < found.page.totalElements ? <div className={c.more}><Button disabled={loading} onClick={more}>글 더 보기</Button></div> : null}
      <SimilarPosts items={similar ?? []} alone={!items.length}>{listOf}</SimilarPosts>
      <div className={c.more}>{showAll}</div>
    </>
  );
}

function Market() {
  const params = useSearchParams(), router = useRouter();
  const type = ALL_TYPES.find((it) => it === params.get("type"));
  const category = type === "USED_GOODS" ? CATEGORIES.find((it) => it.value === params.get("category"))?.value : undefined;
  const now: Shown = { type, category, query: params.get("q") ?? "", all: params.get("all") === "1" };
  function show(change: Partial<Shown>) {
    const next = { ...now, ...change }, to = new URLSearchParams();
    if (next.type) to.set("type", next.type);
    if (next.category) to.set("category", next.category);
    if (next.query) to.set("q", next.query);
    if (next.all) to.set("all", "1");
    router.replace(to.size ? `/market?${to}` : "/market", { scroll: false });
  }
  function search(e: React.FormEvent<HTMLFormElement>) {
    e.preventDefault();
    show({ query: String(new FormData(e.currentTarget).get("q")).trim() });
  }
  // 휴대폰에서는 고른 종류가 화면 밖에 있을 수 있다
  const types = useRef<HTMLDivElement>(null);
  useEffect(() => {
    const row = types.current, chosen = row?.querySelector<HTMLElement>("[aria-pressed=true]");
    if (row && chosen) row.scrollLeft = chosen.offsetLeft - (row.clientWidth - chosen.offsetWidth) / 2;
  }, [type]);
  return (
    <div className={s.page}>
      <header className={`${c.head} ${s.head}`}>
        <h1>장터</h1>
        <Link href="/market/write" className={c.write}><Icon name="pen" size={20} />글 올리기</Link>
      </header>
      <form key={now.query} className={s.search} role="search" onSubmit={search}>
        <button type="submit" aria-label="검색하기"><Icon name="search" size={22} /></button>
        <input name="q" type="search" defaultValue={now.query} aria-label="찾을 물건, 메뉴, 할 일" placeholder="물건, 메뉴, 할 일로 찾아보세요" />
        {now.query ? <button type="button" aria-label="찾는 말 지우기" onClick={() => show({ query: "" })}><Icon name="no" size={20} /></button> : null}
      </form>
      <div ref={types} className={`${c.chips} ${s.types}`} role="group" aria-label="종류 고르기">
        <Chip selected={!type} onClick={() => show({ type: undefined, category: undefined, all: false })}>전체</Chip>
        {TYPES.map((it) => <Chip key={it.value} selected={it.value === type} onClick={() => show({ type: it.value, category: undefined })}>{it.label}</Chip>)}
      </div>
      {type === "USED_GOODS" ? (
        <div className={s.categories} role="group" aria-label="분류 고르기">
          <button type="button" aria-pressed={!category} onClick={() => show({ category: undefined })}>전체</button>
          {CATEGORIES.map((it) => <button key={it.value} type="button" aria-pressed={it.value === category} onClick={() => show({ category: it.value })}>{it.label}</button>)}
        </div>
      ) : null}
      {type || now.query || now.all ? <Results key={JSON.stringify(now)} {...now} onAll={() => show({ all: true })} onReset={() => router.replace("/market")} /> : <HomeSections />}
    </div>
  );
}

// 고른 종류와 찾는 말을 주소에 두어, 글을 보고 뒤로 오면 보던 목록이 그대로다
export default function MarketPage() {
  return <Suspense><Market /></Suspense>;
}
