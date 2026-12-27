"use client";

import { use } from "react";
import { FormSkeleton } from "@/components/community/PostSkeleton";
import { LoadFailed, Missing } from "@/components/state/AppStates";
import { getEmoticonApplications } from "@/lib/api";
import { useLoad } from "@/lib/useLoad";
import { EmoticonForm } from "../../../EmoticonForm";

export default function EditEmoticonPage({ params }: { params: Promise<{ id: string }> }) {
  const { id } = use(params), { value, error } = useLoad(getEmoticonApplications);
  if (error) return <LoadFailed title="이모티콘을 불러오지 못했어요" desc={error} />;
  if (!value) return <FormSkeleton />;
  const mine = value.find((it) => it.id === id && (it.status === "PENDING" || it.status === "REJECTED"));
  return mine ? <EmoticonForm mine={mine} /> : <Missing title="고칠 이모티콘을 찾지 못했어요" />;
}
