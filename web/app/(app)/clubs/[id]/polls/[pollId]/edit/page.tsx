"use client";

import { use, useCallback } from "react";
import { FormSkeleton } from "@/components/community/PostSkeleton";
import { clubApi } from "@/lib/api";
import { useLoad } from "@/lib/useLoad";
import { ManagedClub } from "../../../manage/ManagedClub";
import { ClubFailed } from "../../../../ClubFailed";
import { PollForm } from "../../../../PollForm";

export default function EditPollPage({ params }: { params: Promise<{ id: string; pollId: string }> }) {
  const { id, pollId } = use(params), { value: old, failure } = useLoad(useCallback(() => clubApi.getPoll(id, pollId), [id, pollId]));
  if (failure) return <ClubFailed failure={failure} what="투표를" />;
  return <ManagedClub id={id}>{() => (old ? <PollForm clubId={id} old={old} /> : <FormSkeleton />)}</ManagedClub>;
}
