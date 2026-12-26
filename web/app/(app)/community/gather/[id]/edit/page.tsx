"use client";

import { use, useCallback } from "react";
import { FormSkeleton } from "@/components/community/PostSkeleton";
import { GatherForm } from "@/components/gather/GatherForm";
import { LoadFailed, Missing } from "@/components/state/AppStates";
import { ApiError, getGathering } from "@/lib/api";
import { useLoad } from "@/lib/useLoad";

export default function GatherEditPage({ params }: { params: Promise<{ id: string }> }) {
  const { id } = use(params), { value, error, failure } = useLoad(useCallback(() => getGathering(id), [id]));
  if (failure instanceof ApiError && (failure.status === 404 || failure.status === 400)) return <Missing title="글을 찾지 못했어요" />;
  if (error) return <LoadFailed title="글을 불러오지 못했어요" desc={error} />;
  if (value && !value.item.mine) return <Missing title="내가 올린 글만 고칠 수 있어요" />;
  return value ? <GatherForm detail={value} /> : <FormSkeleton />;
}
