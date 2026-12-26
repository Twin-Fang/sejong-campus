import Link from "next/link";
import { Icon } from "@/components/Icon";
import type { Shop, ShopDeal } from "@/lib/api";
import { endsLabel, kindOf, NEARBY, openText } from "@/lib/shop";
import s from "./shop.module.css";

export const Tag = ({ hot, children }: { hot?: boolean; children: string }) => <em className={s.tag} data-hot={hot || undefined}>{children}</em>;
/** 술집과 광고는 이름 옆에 분명히 적는다 */
export const Tags = ({ shop }: { shop: Shop }) => <>{shop.kind === "BAR" ? <Tag hot>19세부터</Tag> : null}{shop.ad ? <Tag hot>광고</Tag> : null}{shop.closed ? <Tag>문을 닫은 것 같아요</Tag> : null}</>;

/** 맛집 목록의 한 줄 */
export function ShopRow({ shop }: { shop: Shop }) {
  const kind = kindOf(shop.kind);
  return (
    <Link href={`${NEARBY}/${shop.id}`} className={s.shop}>
      <span className={s.face} data-kind={shop.kind}><Icon name={kind.icon} size={32} /></span>
      <span>
        {shop.deal ? <strong>제휴 · {shop.deal}</strong> : null}
        <b>{shop.name}<Tags shop={shop} /></b>
        <small>{[shop.area, kind.label, openText(shop)].filter(Boolean).join(" · ")}</small>
        <small>{shop.againCount ? `${shop.againCount.toLocaleString("ko-KR")}명이 또 갈래요` : shop.address}</small>
      </span>
    </Link>
  );
}

const DealBody = ({ deal }: { deal: ShopDeal }) => {
  const { shop, photo } = deal;
  return (
    <>
      {/* eslint-disable-next-line @next/next/no-img-element -- 우리 API가 준 사진이라 Next 이미지 서버를 거치지 않는다 */}
      <span className={s.photo} data-kind={shop?.kind}>{photo ? <img src={photo.url} alt="" loading="lazy" /> : <Icon name={shop ? kindOf(shop.kind).icon : "ticket"} size={40} />}</span>
      <span>
        <small>{shop ? [shop.area, kindOf(shop.kind).label].filter(Boolean).join(" · ") : deal.account.name}{shop ? <Tags shop={shop} /> : null}</small>
        <b>{deal.name}</b>
        <strong>{deal.benefit}</strong>
        {deal.terms ? <span>{deal.terms}</span> : null}
        {deal.endsOn ? <small>{deal.ended ? `${endsLabel(deal.endsOn)} 했어요` : endsLabel(deal.endsOn)}</small> : null}
      </span>
    </>
  );
};
/** 제휴 목록의 한 줄. 매장이 없는 제휴는 갈 화면이 없어 올린 단체로 간다 */
export const DealRow = ({ deal }: { deal: ShopDeal }) => <Link href={deal.shop ? `${NEARBY}/${deal.shop.id}` : `/community/accounts/${deal.account.id}?tab=deals`} className={s.deal} data-ended={deal.ended || undefined}><DealBody deal={deal} /></Link>;
/** 누를 수 없는 제휴 한 줄. 맡은 학생이 관리하는 자리에서 쓴다 */
export const DealCard = ({ deal }: { deal: ShopDeal }) => <div className={s.deal} data-ended={deal.ended || undefined}><DealBody deal={deal} /></div>;
