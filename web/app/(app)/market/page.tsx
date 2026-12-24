"use client";

import Link from "next/link";
import { useRouter, useSearchParams } from "next/navigation";
import { Suspense, useEffect, useState } from "react";
import { Button } from "@/components/Button";
import { Chip } from "@/components/Chip";
import { CommunityTabs } from "@/components/community/CommunityTabs";
import c from "@/components/community/community.module.css";
import { Icon } from "@/components/Icon";
import { ItemRow } from "@/components/market/ItemRow";
import s from "@/components/market/market.module.css";
import { Skeleton, THREE } from "@/components/Skeleton";
import { getMarketItems, type MarketItem, type PageOf } from "@/lib/api";
import { attempt, reasonOf } from "@/lib/community";

/** 찾는 말과 거르기가 바뀌면 key로 새로 그린다 */
function Items({ query, onSaleOnly }: { query: string; onSaleOnly: boolean }) {
  const [found, setFound] = useState<PageOf<MarketItem> | null>(null);
  const [error, setError] = useState(""), [pages, setPages] = useState(1), [loading, setLoading] = useState(false);
  useEffect(() => {
    let alive = true;
    getMarketItems(query, onSaleOnly, 0).then((page) => { if (alive) setFound(page); }, (err) => { if (alive) setError(reasonOf(err)); });
    return () => { alive = false; };
  }, [query, onSaleOnly]);
  async function more() {
    setLoading(true);
    await attempt(async () => {
      const next = await getMarketItems(query, onSaleOnly, pages);
      setFound((now) => ({ ...next, content: [...(now?.content ?? []), ...next.content.filter((it) => !now?.content.some((old) => old.id === it.id))] }));
      setPages(pages + 1);
    });
    setLoading(false);
  }
  if (error) return <div className={c.none}><p>책을 불러오지 못했어요. {error}</p><Button onClick={() => location.reload()}>다시 시도하기</Button></div>;
  if (!found) return <ul className={s.items} inert>{THREE.map((i) => <li key={i}><div className={s.item}><Skeleton w="88px" h="88px" /><span><strong><Skeleton w="70%" /></strong><small><Skeleton w="50%" /></small></span></div></li>)}</ul>;
  if (!found.content.length) return <p className={c.none}>{query ? "맞는 책을 찾지 못했어요. 과목 이름으로도 찾아보세요." : "아직 올라온 책이 없어요. 다 쓴 책을 올려 보세요."}</p>;
  return (
    <>
      <ul className={s.items}>{found.content.map((it) => <ItemRow key={it.id} item={it} />)}</ul>
      {pages * 20 < found.page.totalElements ? <div className={c.more}><Button disabled={loading} onClick={more}>책 더 보기</Button></div> : null}
    </>
  );
}

function Market() {
  const params = useSearchParams(), router = useRouter();
  const query = params.get("q") ?? "", all = params.get("all") === "1";
  function show(nextQuery: string, nextAll: boolean) {
    const next = new URLSearchParams();
    if (nextQuery) next.set("q", nextQuery);
    if (nextAll) next.set("all", "1");
    router.replace(next.size ? `/market?${next}` : "/market", { scroll: false });
  }
  function search(e: React.FormEvent<HTMLFormElement>) {
    e.preventDefault();
    show(String(new FormData(e.currentTarget).get("q")).trim(), all);
  }
  return (
    <div className={s.page}>
      <CommunityTabs current="/market" />
      <header className={c.head}>
        <h1>책 장터</h1>
        <Link href="/market/write" className={c.write}><Icon name="pen" size={20} />책 올리기</Link>
      </header>
      <p className={s.about}>다 쓴 책을 세종대 학생끼리 사고팔아요. 돈은 만나서 직접 주고받아요.</p>
      <form className={c.search} role="search" onSubmit={search}><input name="q" type="search" defaultValue={query} aria-label="찾을 책이나 과목" placeholder="책 제목이나 과목으로 찾아보세요" /><Button type="submit">검색하기</Button></form>
      <div className={c.chips} role="group" aria-label="거래 상태 고르기">
        <Chip selected={!all} onClick={() => show(query, false)}>거래할 수 있는 책</Chip>
        <Chip selected={all} onClick={() => show(query, true)}>전체</Chip>
      </div>
      <Items key={`${query}/${all}`} query={query} onSaleOnly={!all} />
    </div>
  );
}

// 찾는 말을 주소에 두어, 책을 보고 뒤로 오면 보던 목록이 그대로다
export default function MarketPage() {
  return <Suspense><Market /></Suspense>;
}
