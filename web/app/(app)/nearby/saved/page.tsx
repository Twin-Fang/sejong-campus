"use client";

import { useEffect, useState } from "react";
import { BackLink } from "@/components/BackLink";
import { Button } from "@/components/Button";
import c from "@/components/community/community.module.css";
import { ShopRow } from "@/components/shop/Rows";
import s from "@/components/shop/shop.module.css";
import { Skeleton, Waiting } from "@/components/Skeleton";
import { SectionFailed } from "@/components/state/AppStates";
import { getSavedShops, type Paged, type Shop } from "@/lib/api";
import { attempt, reasonOf } from "@/lib/community";
import { NEARBY } from "@/lib/shop";

/** 저장한 가게. 저장한 술집은 여기에서 바로 보인다 */
export default function SavedShopsPage() {
  const [found, setFound] = useState<Paged<Shop> | null>(null), [error, setError] = useState(""), [loading, setLoading] = useState(false);
  useEffect(() => { getSavedShops().then(setFound, (err) => setError(reasonOf(err))); }, []);
  async function more() {
    setLoading(true);
    await attempt(async () => { const next = await getSavedShops(found!.page.number + 1); setFound((now) => ({ ...next, content: [...now!.content, ...next.content] })); });
    setLoading(false);
  }
  return (
    <div className={s.page}>
      <BackLink className={`${c.back} hit`} home={NEARBY} />
      <header className={s.head}><h1>저장한 가게</h1></header>
      {error ? <SectionFailed className={s.none} message={`저장한 가게를 불러오지 못했어요. ${error}`} /> : !found ? <Waiting><p><Skeleton h="72px" radius="16" /></p></Waiting>
        : found.content.length ? <ul className={s.rows}>{found.content.map((it) => <li key={it.id}><ShopRow shop={it} /></li>)}</ul> : <p className={s.none}>가게 화면에서 &ldquo;저장하기&rdquo;를 누르면 여기에 모여요.</p>}
      {found && found.page.number + 1 < found.page.totalPages ? <div className={s.loadMore}><Button disabled={loading} onClick={() => void more()}>가게 더 보기</Button></div> : null}
    </div>
  );
}
