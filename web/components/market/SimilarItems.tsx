"use client";

import Link from "next/link";
import { useEffect, useState } from "react";
import { getItemsLike, type MarketItem } from "@/lib/api";
import { Price } from "./ItemRow";
import { Thumb } from "./Items";
import n from "./item.module.css";

/** 글 아래의 비슷한 물건. 글을 먼저 보이고 따로 받는다. 없거나 받지 못하면 제목까지 보이지 않는다 */
export function SimilarItems({ of: { id, type } }: { of: MarketItem }) {
  const [items, setItems] = useState<MarketItem[]>([]);
  useEffect(() => {
    let alive = true;
    getItemsLike(id).then((found) => { if (alive) setItems(found); }, () => {});
    return () => { alive = false; };
  }, [id]);
  if (!items.length) return null;
  return (
    <section className={n.similar}>
      <h2>{type === "ERRAND" ? "비슷한 글" : "비슷한 물건"}</h2>
      <ul>
        {items.map((it) => (
          <li key={it.id}><Link href={`/market/${it.id}`}><span className={n.photo}><Thumb item={it} icon={40} /></span><span className={n.name}>{it.title}</span><Price item={it} badge /></Link></li>
        ))}
      </ul>
    </section>
  );
}
