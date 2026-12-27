"use client";

import Link from "next/link";
import { Icon } from "@/components/Icon";
import { Skeleton } from "@/components/Skeleton";
import type { Shop, ShopDeal, ShopRequest } from "@/lib/api";
import { endsLabel, kindOf, leftLabel, NEARBY, REQUESTS } from "@/lib/shop";
import s from "./shop.module.css";
import { useSeen, usePlace } from "./usePlace";

const Tag = ({ children }: { children: string }) => <em className={s.tag}>{children}</em>;
/** 술집과 광고는 이름 옆에 분명히 적는다 */
export const Tags = ({ shop }: { shop: Shop }) => <>{shop.kind === "BAR" ? <Tag>19세부터</Tag> : null}{shop.ad ? <Tag>광고</Tag> : null}</>;
/** 카카오맵에서 찾지 못한 가게는 이름 자리에 검색어를 보이고 카카오맵의 가게 화면으로 이어 준다 */
const PlaceLink = ({ shop }: { shop: Shop }) => <a className={s.missing} href={shop.placeUrl} target="_blank" rel="noopener noreferrer">카카오맵에서 가게 보기</a>;

const Name = ({ shop, name }: { shop: Shop; name?: string | null }) => (name === undefined ? <Skeleton w="7em" /> : <>{name ?? shop.query}<Tags shop={shop} /></>);
const Face = ({ shop }: { shop: Shop }) => <span className={s.face} data-kind={shop.kind}><Icon name={kindOf(shop.kind).icon} size={32} /></span>;
const about = (shop: Shop) => [shop.area, kindOf(shop.kind).label].filter(Boolean).join(" · ");

/** 추천 맛집의 한 줄. 화면에 보일 때 이름과 주소를 불러온다 */
export function ShopRow({ shop }: { shop: Shop }) {
  const [ref, seen] = useSeen<HTMLAnchorElement>(), place = usePlace(shop, seen);
  return (
    <>
      <Link ref={ref} href={`${NEARBY}/${shop.id}`} className={s.shop}>
        <Face shop={shop} />
        <span>
          <b><Name shop={shop} name={place && place.name} /></b>
          <small>{about(shop)}</small>
          {place === null ? null : <small>{place?.address ?? <Skeleton w="11em" />}</small>}
          {shop.againCount ? <small>{shop.againCount.toLocaleString("ko-KR")}명이 또 갈래요</small> : null}
        </span>
      </Link>
      {place === null ? <PlaceLink shop={shop} /> : null}
    </>
  );
}

/** 추천받는 중인 가게의 한 줄 */
export function RequestRow({ request }: { request: ShopRequest }) {
  const { shop, review, state } = request, [ref, seen] = useSeen<HTMLAnchorElement>(), place = usePlace(shop, seen);
  return (
    <>
      <Link ref={ref} href={`${REQUESTS}/${request.id}`} className={s.shop}>
        <Face shop={shop} />
        <span>
          <strong>{state === "OPEN" ? `추천 ${request.votes}/${request.required} · ${leftLabel(request.expiresAt)}` : state === "CLOSED" ? "요청을 내렸어요" : "추천을 다 받지 못했어요"}</strong>
          <b><Name shop={shop} name={place && place.name} /></b>
          <small>{about(shop)}</small>
          {review ? <small>&ldquo;{review.content}&rdquo;</small> : null}
        </span>
      </Link>
      {place === null ? <PlaceLink shop={shop} /> : null}
    </>
  );
}

function DealBody({ deal, name }: { deal: ShopDeal; name?: string | null }) {
  const { shop, photo } = deal;
  return (
    <>
      {/* eslint-disable-next-line @next/next/no-img-element -- 우리 API가 준 사진이라 Next 이미지 서버를 거치지 않는다 */}
      <span className={s.photo} data-kind={shop?.kind}>{photo ? <img src={photo.url} alt="" loading="lazy" /> : <Icon name={shop ? kindOf(shop.kind).icon : "ticket"} size={40} />}</span>
      <span>
        <small>{shop ? about(shop) : deal.account.name}</small>
        <b>{shop ? <Name shop={shop} name={name} /> : deal.name}</b>
        <strong>{deal.benefit}</strong>
        {deal.terms ? <span>{deal.terms}</span> : null}
        {deal.endsOn ? <small>{deal.ended ? `${endsLabel(deal.endsOn)} 했어요` : endsLabel(deal.endsOn)}</small> : null}
      </span>
    </>
  );
}

/** 제휴 목록의 한 줄. 매장이 없는 제휴는 갈 화면이 없어 올린 단체로 간다 */
export function DealRow({ deal }: { deal: ShopDeal }) {
  const { shop } = deal, [ref, seen] = useSeen<HTMLAnchorElement>(), place = usePlace(shop, seen);
  return (
    <>
      <Link ref={ref} href={shop ? `${NEARBY}/${shop.id}` : `/community/accounts/${deal.account.id}?tab=deals`} className={s.deal} data-ended={deal.ended || undefined}><DealBody deal={deal} name={place && place.name} /></Link>
      {shop && place === null ? <PlaceLink shop={shop} /> : null}
    </>
  );
}

/** 누를 수 없는 제휴 한 줄. 맡은 학생이 관리하는 자리에서 쓴다 */
export function DealCard({ deal }: { deal: ShopDeal }) {
  const [ref, seen] = useSeen<HTMLDivElement>(), place = usePlace(deal.shop, seen);
  return <div ref={ref} className={s.deal} data-ended={deal.ended || undefined}><DealBody deal={deal} name={place && place.name} /></div>;
}
