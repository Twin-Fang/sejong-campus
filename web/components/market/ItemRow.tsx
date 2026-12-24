import Link from "next/link";
import { Icon } from "@/components/Icon";
import type { MarketItem } from "@/lib/api";
import { ago } from "@/lib/community";
import { CONDITIONS, labelOf, priceText, STATUSES } from "@/lib/market";
import s from "./market.module.css";
import ui from "@/components/ui.module.css";

export function ItemRow({ item }: { item: MarketItem }) {
  return (
    <li>
      <Link href={`/market/${item.id}`} className={s.item} data-sold={item.status === "SOLD" ? "" : undefined}>
        {/* eslint-disable-next-line @next/next/no-img-element -- 우리 API가 준 사진이라 Next 이미지 서버를 거치지 않는다 */}
        <span className={s.thumb}>{item.imageUrl ? <img src={item.imageUrl} alt="" width={88} height={88} loading="lazy" /> : <Icon name="knowledge" size={28} />}</span>
        <span>
          <strong>{item.title}</strong>
          <small>{[item.course, labelOf(CONDITIONS, item.condition), item.place].filter(Boolean).join(" · ")}</small>
          <span className={s.price}>{item.status === "ON_SALE" ? null : <em className={ui.state}>{labelOf(STATUSES, item.status)}</em>}<b>{priceText(item.price)}</b></span>
          <small>{item.author} · {ago(item.createdAt)}{item.commentCount ? ` · 댓글 ${item.commentCount}` : ""}</small>
        </span>
      </Link>
    </li>
  );
}
