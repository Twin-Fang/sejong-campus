import Link from "next/link";
import { Icon } from "@/components/Icon";
import t from "@/components/market/trade.module.css";
import { Skeleton, THREE } from "@/components/Skeleton";
import type { Gathering } from "@/lib/api";
import { aboutOf, fareOf, GATHER, kindOf, seatsOf, seatsText, timeOf } from "@/lib/gather";
import { isToday, whenLabel } from "@/lib/when";
import s from "./gather.module.css";

const MAX_DOTS = 10;

/** 모인 자리와 남은 자리 */
export function Seats({ item }: { item: Gathering }) {
  const { capacity, participantCount, closed } = item;
  return (
    <span className={`${t.seats} ${s.seats}`}>
      {capacity > MAX_DOTS ? <span>{capacity}명 중 {participantCount}명</span> : <span aria-hidden="true">{Array.from({ length: capacity }, (_, i) => <i key={i} data-on={i < participantCount ? "" : undefined} />)}</span>}
      <em data-hot={!closed && seatsOf(item) === 1 ? "" : undefined}>{seatsText(item)}</em>
    </span>
  );
}

/** 글 한 줄: 종류 그림, 때, 제목, 곁들인 말, 자리. note를 주면 자리 대신 보인다 */
export function GatherRow({ item, note }: { item: Gathering; note?: string }) {
  return (
    <Link href={`${GATHER}/${item.id}`} className={s.row} data-closed={item.closed ? "" : undefined}>
      <Icon name={kindOf(item.type).icon} size={26} />
      <span>
        <time dateTime={item.deadline} data-hot={!item.closed && isToday(item.deadline) ? "" : undefined}>{timeOf(item)}</time>
        <strong>{item.title}</strong>
        <small>{aboutOf(item)}</small>
        {note ? <span className={s.note}>{note}</span> : <Seats item={item} />}
      </span>
    </Link>
  );
}

/** 택시 한 줄. 도착이 이미 정해진 목록이면 때를, 여러 곳이 섞인 목록(place)이면 도착을 크게 적는다 */
export function TaxiRow({ item, place, distance }: { item: Gathering; place?: boolean; /** 고른 곳에서 얼마나 떨어졌는지: "동서울터미널에서 약 2.2km" */ distance?: string }) {
  const when = <time dateTime={item.deadline} data-hot={place && !item.closed && isToday(item.deadline) ? "" : undefined}>{whenLabel(item.deadline)}</time>;
  return (
    <Link href={`${GATHER}/${item.id}`} className={s.taxi} data-closed={item.closed ? "" : undefined}>
      <span>{place ? <><strong>{item.destination}</strong>{when}</> : <strong>{when}</strong>}</span>
      <b>{item.departure}에서 떠나요</b>
      {distance ? <small>{distance}</small> : null}
      <small>{fareOf(item)}</small>
      <Seats item={item} />
    </Link>
  );
}

export const RowsSkeleton = () => <ul className={s.rows} inert>{THREE.map((i) => <li key={i}><div className={s.row}><Skeleton w="26px" h="26px" radius="full" /><span><small><Skeleton w="5em" /></small><strong><Skeleton w="70%" /></strong><small><Skeleton w="50%" /></small></span></div></li>)}</ul>;
