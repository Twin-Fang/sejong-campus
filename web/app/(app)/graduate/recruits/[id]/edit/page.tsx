"use client";

import { use, useEffect, useState } from "react";
import { FormSkeleton } from "@/components/community/PostSkeleton";
import { LabPostForm } from "@/components/labpost/LabPostForm";
import { LoadFailed, Missing } from "@/components/state/AppStates";
import { ApiError, getLabPost, type LabPostDetail } from "@/lib/api";
import { reasonOf } from "@/lib/community";

export default function RecruitEditPage({ params }: { params: Promise<{ id: string }> }) {
  const { id } = use(params);
  const [detail, setDetail] = useState<LabPostDetail | null>(null), [error, setError] = useState<unknown>(null);
  useEffect(() => { getLabPost(id).then(setDetail, setError); }, [id]);
  if (error instanceof ApiError && (error.status === 404 || error.status === 400)) return <Missing title="글을 찾지 못했어요" />;
  if (error) return <LoadFailed title="글을 불러오지 못했어요" desc={reasonOf(error)} />;
  if (detail && !detail.mine) return <Missing title="내가 쓴 글만 고칠 수 있어요" />;
  return detail ? <LabPostForm detail={detail} /> : <FormSkeleton />;
}
