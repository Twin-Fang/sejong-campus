import Link from "next/link";
import { Icon } from "@/components/Icon";
import { Skeleton, THREE } from "@/components/Skeleton";
import type { MarketItem, MarketType } from "@/lib/api";
import { ago } from "@/lib/community";
import { gathered, priceText, stateOf, untilLabel, won } from "@/lib/market";
import { isToday } from "@/lib/when";
import { Thumb } from "./Items";
import n from "./item.module.css";

/** 받지 않는 글의 띠. 아직 거래할 수 있는 예약 중만 옅다 */
export function StateBadge({ item }: { item: MarketItem }) {
  const { on, label } = stateOf(item);
  return on ? null : <span className={n.badge} data-soft={item.closed ? undefined : ""}>{label}</span>;
}

/** 금액 앞에 적는 말. 공동구매는 1명이 낼 돈, 심부름은 사례금이다 */
export const PRICE_NOTE: Partial<Record<MarketType, string>> = { GROUP_BUY: "1명에", ERRAND: "사례금" };

/** 종류를 고른 목록의 한 줄. 심부름은 사진이 없어 글만 넓게 쓴다 */
function ItemRow({ item }: { item: MarketItem }) {
  const { type, title, place, price, deadline, closed, participantCount } = item, used = type === "USED_GOODS", errand = type === "ERRAND";
  const people = type === "GROUP_BUY" ? gathered(item) : participantCount ? `${participantCount}명이 지원했어요` : null;
  return (
    <Link href={`/market/${item.id}`} className={n.row}>
      {errand ? null : <span className={n.photo}><Thumb item={item} icon={40} /></span>}
      <span className={n.text}>
        <span className={n.name}>{title}</span>
        <span className={n.sub}><span>{place}</span><span data-hot={!closed && deadline !== null && isToday(deadline) ? "" : undefined}>{used ? ago(item.createdAt) : untilLabel(deadline!)}</span></span>
        <span className={n.price}><StateBadge item={item} />{used ? null : <small>{PRICE_NOTE[type]}</small>}{used ? priceText(price) : won(price)}</span>
        {used || !people ? null : <span className={n.people}><Icon name="people" size={16} />{people}</span>}
      </span>
    </Link>
  );
}

export const ItemRows = ({ items }: { items: MarketItem[] }) => <ul className={n.rows}>{items.map((it) => <li key={it.id}><ItemRow item={it} /></li>)}</ul>;

/** 불러오는 동안의 목록 */
export function ItemRowsSkeleton({ type }: { type: MarketType }) {
  return (
    <ul className={n.rows} inert>
      {THREE.map((i) => (
        <li key={i}>
          <div className={n.row}>
            {type === "ERRAND" ? null : <span className={n.photo}><Skeleton h="100%" /></span>}
            <span className={n.text}><span className={n.name}><Skeleton w="80%" /></span><span className={n.sub}><Skeleton w="8em" /></span><span className={n.price}><Skeleton w="5em" /></span></span>
          </div>
        </li>
      ))}
    </ul>
  );
}
