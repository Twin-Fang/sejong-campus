"use client";

import { use, useEffect, useState } from "react";
import { FormSkeleton } from "@/components/community/PostSkeleton";
import { ItemForm } from "@/components/market/ItemForm";
import { LoadFailed, Missing } from "@/components/state/AppStates";
import { ApiError, getMarketItem, type MarketDetail } from "@/lib/api";
import { reasonOf } from "@/lib/community";

export default function MarketEditPage({ params }: { params: Promise<{ id: string }> }) {
  const { id } = use(params);
  const [detail, setDetail] = useState<MarketDetail | null>(null), [error, setError] = useState<unknown>(null);
  useEffect(() => { getMarketItem(id).then(setDetail, setError); }, [id]);
  if (error instanceof ApiError && (error.status === 404 || error.status === 400)) return <Missing title="글을 찾지 못했어요" />;
  if (error) return <LoadFailed title="글을 불러오지 못했어요" desc={reasonOf(error)} />;
  if (detail && !detail.mine) return <Missing title="내가 올린 글만 고칠 수 있어요" />;
  return detail ? <ItemForm detail={detail} /> : <FormSkeleton />;
}
