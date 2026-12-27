import type { ReactNode } from "react";
import m from "@/components/market/market.module.css";
import { Skeleton } from "@/components/Skeleton";
import type { Shop } from "@/lib/api";
import type { Place } from "@/lib/kakao";
import s from "./shop.module.css";

/** 카카오맵에서 불러온 주소와 카카오맵으로 가는 링크. 찾지 못했으면 이름 자리에 검색어가 보이는 까닭을 알린다 */
export function PlaceFacts({ shop, place, children }: { shop: Shop; place: Place | null | undefined; children?: ReactNode }) {
  return (
    <>
      <dl className={m.facts}>{place === null ? null : <div><dt>있는 곳</dt><dd>{place?.address ?? <Skeleton w="11em" />}</dd></div>}{children}</dl>
      {place === null ? <p className={s.hint}>카카오맵에서 가게 이름을 불러오지 못해, 추천할 때 쓴 검색어를 보여 드려요.</p> : null}
      <a className={s.kakao} href={shop.placeUrl} target="_blank" rel="noopener noreferrer">카카오맵에서 보기<small>여는 시간과 전화번호를 볼 수 있어요</small></a>
    </>
  );
}
