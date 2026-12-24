import Link from "next/link";
import type { ReactNode } from "react";
import { Avatar } from "@/components/Avatar";
import { Icon } from "@/components/Icon";
import { Skeleton, THREE } from "@/components/Skeleton";
import ui from "@/components/ui.module.css";
import type { AvatarCode, MarketItem, MarketType } from "@/lib/api";
import { ago } from "@/lib/community";
import { CATEGORIES, clock, dayLabel, gathered, isToday, labelOf, priceText, seatsLabel, seatsLeft, stateOf, summaryOf, typeOf, untilLabel, won } from "@/lib/market";
import s from "./trade.module.css";

const hrefOf = (item: MarketItem) => `/market/${item.id}`;
const faded = (item: MarketItem) => (item.closed ? "" : undefined);

/** 글의 첫 사진. 없으면 종류 그림을 보인다 */
export function Thumb({ item }: { item: MarketItem }) {
  // eslint-disable-next-line @next/next/no-img-element -- 우리 API가 준 사진이라 Next 이미지 서버를 거치지 않는다
  return <span className={s.pic}>{item.imageUrl ? <img src={item.imageUrl} alt="" loading="lazy" /> : <Icon name={typeOf(item.type).icon} size={28} />}</span>;
}

/** 캐릭터. 서버가 알려 주지 않은 학생은 사람 그림이다 */
export const Face = ({ code, size }: { code?: AvatarCode; size: number }) =>
  code ? <Avatar code={code} size={size} /> : <span className={s.face} style={{ width: size, height: size }}><Icon name="person" size={size / 2} /></span>;

/** 모인 인원. 칸이 너무 많으면 모인 만큼만 이어서 칠한다 */
export function Bar({ item }: { item: MarketItem }) {
  const goal = item.capacity ?? 1, count = Math.min(item.participantCount, goal);
  return (
    <span className={s.bar} role="img" aria-label={gathered(item)}>
      {goal > 20 ? <><i data-on="" style={{ flex: count }} /><i style={{ flex: goal - count }} /></> : Array.from({ length: goal }, (_, i) => <i key={i} data-on={i < count ? "" : undefined} />)}
    </span>
  );
}

function Sale({ item }: { item: MarketItem }) {
  return (
    <Link href={hrefOf(item)} className={s.sale} data-closed={faded(item)}>
      <Thumb item={item} />
      <strong>{item.title}</strong>
      <span className={s.price}>{item.status === "ON_SALE" ? null : <em className={ui.state}>{stateOf(item).label}</em>}<b>{priceText(item.price)}</b></span>
      <small>{item.brandNew ? "새 제품 · " : ""}{item.category ? <span className={s.category}>{labelOf(CATEGORIES, item.category)} · </span> : null}{ago(item.createdAt)}</small>
    </Link>
  );
}

function Group({ item }: { item: MarketItem }) {
  const hot = !item.closed && isToday(item.deadline!);
  return (
    <Link href={hrefOf(item)} className={s.group} data-closed={faded(item)}>
      <Thumb item={item} />
      <span><strong>{item.title}</strong><b><small>1명에</small> {won(item.price)}</b></span>
      <span className={s.goal}><Bar item={item} /><span><b>{gathered(item)}</b><em data-hot={hot ? "" : undefined}>{item.closed ? stateOf(item).label : untilLabel(item.deadline!)}</em></span></span>
    </Link>
  );
}

function Meal({ item }: { item: MarketItem }) {
  const left = seatsLeft(item), capacity = item.capacity!;
  return (
    <Link href={hrefOf(item)} className={s.meal} data-closed={faded(item)}>
      <time dateTime={item.deadline!}>{clock(item.deadline!)}</time>
      <span>
        <strong>{item.title}</strong>
        <small>{item.place}</small>
        <span className={s.seats}>
          {capacity > 8 ? null : <span aria-hidden="true">{Array.from({ length: capacity }, (_, i) => <i key={i} data-on={i < item.participantCount ? "" : undefined} />)}</span>}
          <em data-hot={!item.closed && left === 1 ? "" : undefined}>{item.closed ? stateOf(item).label : seatsLabel(left)}</em>
        </span>
      </span>
    </Link>
  );
}

function Errand({ item }: { item: MarketItem }) {
  return (
    <Link href={hrefOf(item)} className={s.errand} data-closed={faded(item)}>
      <span><b><small>사례금</small> {won(item.price)}</b><em data-hot={!item.closed && isToday(item.deadline!) ? "" : undefined}>{item.closed ? stateOf(item).label : untilLabel(item.deadline!)}</em></span>
      <strong>{item.title}</strong>
      <small>{ago(item.createdAt)}{item.participantCount ? ` · ${item.participantCount}명이 해보겠다고 했어요` : ""}</small>
    </Link>
  );
}

const ROWS: Record<MarketType, { Row: (props: { item: MarketItem }) => ReactNode; list: string }> = {
  USED_GOODS: { Row: Sale, list: s.sales }, GROUP_BUY: { Row: Group, list: s.groups }, MEAL: { Row: Meal, list: s.lines }, ERRAND: { Row: Errand, list: s.lines },
};

/** 한 종류의 글. 종류마다 먼저 보이는 것이 다르다: 사진과 가격, 모인 인원, 먹는 시각, 사례금 */
export function TypeItems({ type, items }: { type: MarketType; items: MarketItem[] }) {
  const { Row, list } = ROWS[type];
  return <ul className={list}>{items.map((it) => <li key={it.id}><Row item={it} /></li>)}</ul>;
}

/** 같이 먹기는 먹는 날로 묶고 이른 시각부터 보인다 */
export function MealDays({ items }: { items: MarketItem[] }) {
  const days = [...new Set(items.map((it) => dayLabel(it.deadline!)))];
  return days.map((day) => <section key={day} className={s.day}><h2>{day}</h2><TypeItems type="MEAL" items={items.filter((it) => dayLabel(it.deadline!) === day)} /></section>);
}

/** 종류가 섞인 목록의 한 줄. 검색 결과와 내 거래가 쓴다 */
export function MixedRow({ item, line = summaryOf(item), hot, done = item.closed, action }: { item: MarketItem; line?: string; hot?: boolean; done?: boolean; action?: ReactNode }) {
  return (
    <li className={s.mixed} data-closed={done ? "" : undefined}>
      <Link href={hrefOf(item)}>
        <Thumb item={item} />
        <span><small>{typeOf(item.type).label}</small><strong>{item.title}</strong><em data-hot={hot ? "" : undefined}>{line}</em></span>
        {action ? null : <Icon name="next" size={20} />}
      </Link>
      {action}
    </li>
  );
}

/** 불러오는 동안의 목록 */
export function ItemsSkeleton({ type }: { type?: MarketType }) {
  if (type === "USED_GOODS") return <ul className={s.sales} inert>{THREE.map((i) => <li key={i}><div className={s.sale}><span className={s.pic} /><strong><Skeleton w="80%" /></strong><span className={s.price}><b><Skeleton w="5em" /></b></span><small><Skeleton w="60%" /></small></div></li>)}</ul>;
  return <ul className={s.lines} inert>{THREE.map((i) => <li key={i} className={s.mixed}><div><span className={s.pic} /><span><small><Skeleton w="4em" /></small><strong><Skeleton w="70%" /></strong><em><Skeleton w="50%" /></em></span></div></li>)}</ul>;
}
