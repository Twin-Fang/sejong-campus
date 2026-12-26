"use client";

import { useSearchParams } from "next/navigation";
import { Suspense, useCallback } from "react";
import { Consent } from "@/components/community/Consent";
import { ReviewForm } from "@/components/shop/ReviewForm";
import { picked } from "@/components/shop/ShopFind";
import s from "@/components/shop/shop.module.css";
import { Waiting } from "@/components/Skeleton";
import { LoadFailed } from "@/components/state/AppStates";
import { getShop, getShopAreas, getShopReviews } from "@/lib/api";
import { useMe } from "@/lib/me";
import { useLoad } from "@/lib/useLoad";

/** shop이 있으면 그 가게를 추천한다. 이미 쓴 가게면 쓴 것을 고친다 */
function New() {
  const id = useSearchParams().get("shop");
  const { value, error } = useLoad(useCallback(async () => {
    const [areas, shop, reviews] = await Promise.all([getShopAreas(), id ? getShop(id) : null, id ? getShopReviews(id) : null]);
    return { areas, shop: shop && picked(shop.shop), old: reviews?.content.find((it) => it.mine) ?? null };
  }, [id]));
  if (error) return <LoadFailed title="추천을 쓸 준비를 하지 못했어요" desc={error} />;
  return value ? <ReviewForm {...value} /> : <Waiting><div className={s.form} /></Waiting>;
}

// 한 줄 평에는 이름이 보여 커뮤니티 이용에 동의한 학생만 쓴다
export default function NewShopReviewPage() {
  return useMe().communityConsented ? <Suspense><New /></Suspense> : <Consent />;
}
