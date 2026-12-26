"use client";

import { use, useCallback } from "react";
import { BackLink } from "@/components/BackLink";
import c from "@/components/community/community.module.css";
import { getClubGuide } from "@/lib/api";
import { useLoad } from "@/lib/useLoad";
import { whenLabel } from "@/lib/when";
import s from "../../../../clubs.module.css";
import { ClubFailed } from "../../../../ClubFailed";
import { ClubRowsSkeleton } from "../../../../ClubSkeleton";

export default function GuidePage({ params }: { params: Promise<{ id: string; guideId: string }> }) {
  const { id, guideId } = use(params), { value: guide, failure } = useLoad(useCallback(() => getClubGuide(id, guideId), [id, guideId]));
  if (failure) return <ClubFailed failure={failure} what="안내를" />;
  if (!guide) return <ClubRowsSkeleton />;
  return (
    <div className={s.page}>
      <BackLink className={`${c.back} hit`} home={`/clubs/${id}/manage/guides`} />
      <h1>{guide.title}</h1>
      <p className={s.note}>세종캠퍼스 · {whenLabel(guide.createdAt)}</p>
      <p className={s.text}>{guide.content}</p>
    </div>
  );
}
