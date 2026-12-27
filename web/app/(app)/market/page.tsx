"use client";

import { useRouter, useSearchParams } from "next/navigation";
import { Suspense, useEffect, useRef, useState } from "react";
import { flushSync } from "react-dom";
import { Button } from "@/components/Button";
import c from "@/components/community/community.module.css";
import { Icon } from "@/components/Icon";
import { ItemRows, ItemRowsSkeleton } from "@/components/market/ItemRow";
import { ListHead } from "@/components/market/ListHead";
import { WriteMenu } from "@/components/market/WriteMenu";
import n from "@/components/market/item.module.css";
import s from "@/components/market/trade.module.css";
import { SimilarPosts, useSimilar } from "@/components/Similar";
import { SectionFailed } from "@/components/state/AppStates";
import { getMarketItems, getSimilarMarketItems, type ItemCategory, type MarketItem, type MarketType, type PageOf } from "@/lib/api";
import { attempt, reasonOf } from "@/lib/community";
import { ALL_TYPES, CATEGORIES, TYPES } from "@/lib/market";

const LIST_SIZE = 20;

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
  if (!found || (!found.content.length && !similar)) return <ItemRowsSkeleton type={type} />;
  const items = found.content, showAll = all ? null : <Button variant="link" onClick={onAll}>마감된 글도 보기</Button>;
  if (!items.length && !similar?.length) {
    return (
      <div className={s.blank}>
        <Icon name={query ? "search" : "bag"} size={40} />
        <h2>{query ? "맞는 글을 찾지 못했어요" : "첫 글을 올려 보세요"}</h2>
        <p>{query ? "다른 낱말로 찾거나 새로 올라온 글을 둘러보세요." : "지금 받고 있는 글이 올라오면 여기에 보여요."}</p>
        {type || query ? <Button onClick={onReset}>새로 올라온 글 보기</Button> : null}
        {showAll}
      </div>
    );
  }
  const listOf = (rows: MarketItem[]) => <ItemRows items={rows} mixed={!type} />;
  return (
    <>
      {listOf(items)}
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
  // 휴대폰에서는 찾기 칸이 접혀 있고, 돋보기를 누르면 머리줄 자리에 열린다
  const [finding, setFinding] = useState(false), field = useRef<HTMLInputElement>(null), open = finding || !!now.query;
  function find() {
    flushSync(() => setFinding(true));
    field.current?.focus();
  }
  function endFind() {
    setFinding(false);
    if (now.query) show({ query: "" });
  }
  return (
    <div className={`${s.page} ${n.list}`}>
      <header className={`${c.head} ${s.head}`}>
        <h1>장터</h1>
        <WriteMenu />
      </header>
      <button type="button" className={n.find} aria-label="찾기" aria-expanded={open} onClick={find}><Icon name="search" /></button>
      <div className={n.finder} data-open={open ? "" : undefined}>
        <form key={now.query} className={s.search} role="search" onSubmit={search}>
          <button type="submit" aria-label="검색하기"><Icon name="search" size={22} /></button>
          <input ref={field} name="q" type="search" defaultValue={now.query} aria-label="찾을 물건, 할 일" placeholder="물건이나 할 일로 찾아보세요" />
          {now.query ? <button type="button" aria-label="찾는 말 지우기" onClick={() => show({ query: "" })}><Icon name="no" size={20} /></button> : null}
        </form>
        <button type="button" onClick={endFind}>닫기</button>
      </div>
      <ListHead chosen={type}>
        <div className={n.kinds} role="group" aria-label="종류 고르기">
          <button type="button" aria-pressed={!type} onClick={() => show({ type: undefined, category: undefined, all: false })}>전체</button>
          {TYPES.map((it) => <button key={it.value} type="button" aria-pressed={it.value === type} onClick={() => show({ type: it.value, category: undefined })}>{it.label}</button>)}
        </div>
        {type === "USED_GOODS" ? (
          <div className={s.categories} role="group" aria-label="분류 고르기">
            <button type="button" aria-pressed={!category} onClick={() => show({ category: undefined })}>전체</button>
            {CATEGORIES.map((it) => <button key={it.value} type="button" aria-pressed={it.value === category} onClick={() => show({ category: it.value })}>{it.label}</button>)}
          </div>
        ) : null}
      </ListHead>
      <Results key={JSON.stringify(now)} {...now} onAll={() => show({ all: true })} onReset={() => router.replace("/market")} />
    </div>
  );
}

// 고른 종류와 찾는 말을 주소에 두어, 글을 보고 뒤로 오면 보던 목록이 그대로다
export default function MarketPage() {
  return <Suspense><Market /></Suspense>;
}
