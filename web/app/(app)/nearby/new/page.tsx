"use client";

import { useRouter, useSearchParams, type ReadonlyURLSearchParams } from "next/navigation";
import { Suspense, useCallback, useEffect } from "react";
import { Consent } from "@/components/community/Consent";
import { ReviewForm } from "@/components/shop/ReviewForm";
import s from "@/components/shop/shop.module.css";
import { Waiting } from "@/components/Skeleton";
import { LoadFailed } from "@/components/state/AppStates";
import { getShop, getShopAreas, getShopRequest, getShopReviews, type ShopReview } from "@/lib/api";
import { useMe } from "@/lib/me";
import { picked, REQUESTS } from "@/lib/shop";
import { useLoad } from "@/lib/useLoad";

/** 세종캠퍼스가 숨긴 한 줄은 요청에 이어 쓰지 않고 새로 쓴다 */
const usable = (review: ShopReview | null) => (review?.hiddenReason ? null : review);

/** shop은 한 줄을 쓰거나 고칠 가게(as=request면 맛집으로 등록해 달라고 요청한다), request는 다시 요청할 끝난 요청이다. 둘 다 없으면 가게부터 찾고, q는 목록에서 찾던 말이다 */
function Write({ params }: { params: ReadonlyURLSearchParams }) {
  const id = params.get("shop"), requestId = params.get("request"), asking = params.get("as") === "request", query = (params.get("q") ?? "").trim().slice(0, 60), router = useRouter();
  const { value, error } = useLoad(useCallback(async () => {
    const areas = await getShopAreas();
    if (requestId) { const { shop, mine, review } = await getShopRequest(requestId); return { areas, shopId: null, start: picked(shop, false), old: mine ? usable(review) : null, open: null }; }
    if (!id) return { areas, shopId: null, start: null, old: null, open: null };
    const { shop, requestId: open } = await getShop(id);
    const mine = (await getShopReviews(id)).content.find((it) => it.mine) ?? null;
    if (asking && !shop.listed) return { areas, shopId: null, start: picked(shop), old: usable(mine), open };
    // 추천받는 중인 요청에 쓴 한 줄은 고칠 수 없어 그 요청으로 보낸다
    return { areas, shopId: shop.id, start: picked(shop), old: mine, open: mine?.requested ? open : null };
  }, [id, requestId, asking])), open = value?.open;
  useEffect(() => { if (open) router.replace(`${REQUESTS}/${open}`); }, [open, router]);
  if (error) return <LoadFailed title="추천을 쓸 준비를 하지 못했어요" desc={error} />;
  return value && !open ? <ReviewForm areas={value.areas} shopId={value.shopId} start={value.start} old={value.old} query={query} /> : <Waiting><div className={s.form} /></Waiting>;
}

/** 가게를 찾다가 제휴 매장을 고르면 주소만 바뀌므로, 주소가 다르면 처음부터 새로 그린다 */
function New() {
  const params = useSearchParams();
  return <Write key={params.toString()} params={params} />;
}

// 한 줄 평에는 이름이 보여 커뮤니티 이용에 동의한 학생만 쓴다
export default function NewShopReviewPage() {
  return useMe().communityConsented ? <Suspense><New /></Suspense> : <Consent />;
}
