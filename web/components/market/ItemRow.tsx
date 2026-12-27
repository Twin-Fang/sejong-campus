import Link from "next/link";
import { Icon } from "@/components/Icon";
import { Skeleton, THREE } from "@/components/Skeleton";
import type { MarketItem, MarketType } from "@/lib/api";
import { ago } from "@/lib/community";
import { gathered, priceText, stateOf, typeOf, untilLabel, won } from "@/lib/market";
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

/** 금액의 줄. badge면 받지 않는 글의 띠를 앞에 붙인다 */
export const Price = ({ item, badge }: { item: MarketItem; badge?: boolean }) => (
  <span className={n.price}>{badge ? <StateBadge item={item} /> : null}{item.type === "USED_GOODS" ? priceText(item.price) : <><small>{PRICE_NOTE[item.type]}</small>{won(item.price)}</>}</span>
);

/** 대화한 채팅방과 관심의 수. 0인 것은 숨기고, 모인 사람(people)이 있으면 앞에 적는다 */
export function Counts({ item: { chatCount, likeCount }, people }: { item: MarketItem; people?: string | null }) {
  if (!people && !chatCount && !likeCount) return null;
  return (
    <span className={n.counts}>
      {people ? <span><Icon name="people" size={16} />{people}</span> : null}
      {chatCount ? <span role="img" aria-label={`채팅 ${chatCount}개`}><Icon name="chat" size={17} />{chatCount}</span> : null}
      {likeCount ? <span role="img" aria-label={`관심 ${likeCount}개`}><Icon name="heart" size={18} />{likeCount}</span> : null}
    </span>
  );
}

/** 목록의 한 줄. 심부름은 사진이 없어 글만 넓게 쓰고, 종류가 섞인 목록(mixed)이면 종류 이름도 적는다 */
function ItemRow({ item, mixed }: { item: MarketItem; mixed?: boolean }) {
  const { type, title, place, deadline, closed, participantCount } = item, used = type === "USED_GOODS", errand = type === "ERRAND";
  const people = type === "GROUP_BUY" ? gathered(item) : participantCount ? `${participantCount}명이 지원했어요` : null;
  return (
    <Link href={`/market/${item.id}`} className={n.row}>
      {errand ? null : <span className={n.photo}><Thumb item={item} icon={40} /></span>}
      <span className={n.text}>
        <span className={n.name}>{title}</span>
        <span className={n.sub}>{mixed ? <span>{typeOf(type).label}</span> : null}<span className={n.place}>{place}</span><span data-hot={!closed && deadline !== null && isToday(deadline) ? "" : undefined}>{used ? ago(item.createdAt) : untilLabel(deadline!)}</span></span>
        <Price item={item} badge />
        <Counts item={item} people={used ? null : people} />
      </span>
    </Link>
  );
}

export const ItemRows = ({ items, mixed }: { items: MarketItem[]; mixed?: boolean }) => <ul className={n.rows}>{items.map((it) => <li key={it.id}><ItemRow item={it} mixed={mixed} /></li>)}</ul>;

/** 불러오는 동안의 목록 */
export function ItemRowsSkeleton({ type }: { type?: MarketType }) {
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
