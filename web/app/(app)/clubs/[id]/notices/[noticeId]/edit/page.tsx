"use client";

import { use, useCallback } from "react";
import { FormSkeleton } from "@/components/community/PostSkeleton";
import { clubApi } from "@/lib/api";
import { useLoad } from "@/lib/useLoad";
import { ManagedClub } from "../../../manage/ManagedClub";
import { ClubFailed } from "../../../../ClubFailed";
import { NoticeForm } from "../../../../NoticeForm";

export default function EditNoticePage({ params }: { params: Promise<{ id: string; noticeId: string }> }) {
  const { id, noticeId } = use(params), { value: old, failure } = useLoad(useCallback(() => clubApi.getNotice(id, noticeId), [id, noticeId]));
  if (failure) return <ClubFailed failure={failure} what="공지를" />;
  return <ManagedClub id={id}>{() => (old ? <NoticeForm clubId={id} old={old} /> : <FormSkeleton />)}</ManagedClub>;
}
