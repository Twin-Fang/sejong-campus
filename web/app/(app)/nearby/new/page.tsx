"use client";

import { useRouter, useSearchParams } from "next/navigation";
import { Suspense, useCallback, useEffect } from "react";
import { Consent } from "@/components/community/Consent";
import { ReviewForm } from "@/components/shop/ReviewForm";
import s from "@/components/shop/shop.module.css";
import { Waiting } from "@/components/Skeleton";
import { LoadFailed } from "@/components/state/AppStates";
import { getShop, getShopAreas, getShopRequest, getShopReviews } from "@/lib/api";
import { useMe } from "@/lib/me";
import { picked, REQUESTS } from "@/lib/shop";
import { useLoad } from "@/lib/useLoad";

/** shop은 한 줄을 쓰거나 고칠 가게(제휴만 하는 매장이면 맛집으로 등록해 달라고 요청한다), request는 다시 요청할 끝난 요청이다. 둘 다 없으면 가게부터 찾는다 */
function New() {
  const params = useSearchParams(), id = params.get("shop"), requestId = params.get("request"), router = useRouter();
  const { value, error } = useLoad(useCallback(async () => {
    const areas = await getShopAreas();
    if (requestId) return { areas, shopId: null, start: picked((await getShopRequest(requestId)).shop, false), old: null, open: null };
    if (!id) return { areas, shopId: null, start: null, old: null, open: null };
    const { shop, requestId: open } = await getShop(id);
    if (!shop.listed) return { areas, shopId: null, start: picked(shop), old: null, open };
    return { areas, shopId: shop.id, start: picked(shop), old: (await getShopReviews(id)).content.find((it) => it.mine) ?? null, open: null };
  }, [id, requestId])), open = value?.open;
  useEffect(() => { if (open) router.replace(`${REQUESTS}/${open}`); }, [open, router]);
  if (error) return <LoadFailed title="추천을 쓸 준비를 하지 못했어요" desc={error} />;
  return value && !open ? <ReviewForm key={`${id} ${requestId}`} areas={value.areas} shopId={value.shopId} start={value.start} old={value.old} /> : <Waiting><div className={s.form} /></Waiting>;
}

// 한 줄 평에는 이름이 보여 커뮤니티 이용에 동의한 학생만 쓴다
export default function NewShopReviewPage() {
  return useMe().communityConsented ? <Suspense><New /></Suspense> : <Consent />;
}
