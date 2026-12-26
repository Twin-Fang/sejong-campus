"use client";

import { BackLink } from "@/components/BackLink";
import c from "@/components/community/community.module.css";
import { PagedRows } from "@/components/shop/PagedRows";
import { ShopRow } from "@/components/shop/Rows";
import s from "@/components/shop/shop.module.css";
import { getSavedShops } from "@/lib/api";
import { NEARBY } from "@/lib/shop";

/** 저장한 가게. 저장한 술집과 제휴만 하는 매장도 여기에서 바로 보인다 */
export default function SavedShopsPage() {
  return (
    <div className={s.page}>
      <BackLink className={`${c.back} hit`} home={NEARBY} />
      <header className={s.head}><h1>저장한 가게</h1></header>
      <PagedRows load={getSavedShops} row={(it) => <ShopRow shop={it} />} empty={<p className={s.none}>가게 화면에서 &ldquo;저장하기&rdquo;를 누르면 여기에 모여요.</p>} />
    </div>
  );
}
