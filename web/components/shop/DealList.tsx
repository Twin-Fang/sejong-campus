"use client";

import { useState } from "react";
import { Icon } from "@/components/Icon";
import type { ShopDeal } from "@/lib/api";
import { isBar } from "@/lib/shop";
import { DealRow } from "./Rows";
import s from "./shop.module.css";

const Rows = ({ deals }: { deals: ShopDeal[] }) => <ul className={s.rows}>{deals.map((it) => <li key={it.id}><DealRow deal={it} /></li>)}</ul>;

/** 매장의 제휴, 그 밖의 제휴, 끝난 제휴를 나누어 보인다. 술집은 눌러야 보인다 */
export function DealList({ deals, empty, bars: open = false }: { deals: ShopDeal[]; empty: string; /** 처음부터 술집을 보일지 */ bars?: boolean }) {
  const [bars, setBars] = useState(open), shown = deals.filter((it) => bars || !isBar(it)), hidden = deals.length - shown.length;
  const now = shown.filter((it) => !it.ended && it.shop), others = shown.filter((it) => !it.ended && !it.shop), ended = shown.filter((it) => it.ended);
  return (
    <>
      <Rows deals={now} />
      {hidden ? <button type="button" className={s.more} onClick={() => setBars(true)}><Icon name="beer" />술집 제휴 {hidden}곳 보기<Icon name="next" size={20} /></button> : null}
      {!deals.length ? <p className={s.none}>{empty}</p> : null}
      {others.length ? <section className={s.group}><h2>그 밖의 제휴</h2><Rows deals={others} /></section> : null}
      {ended.length ? <section className={s.group}><h2>끝난 제휴</h2><Rows deals={ended} /></section> : null}
    </>
  );
}
