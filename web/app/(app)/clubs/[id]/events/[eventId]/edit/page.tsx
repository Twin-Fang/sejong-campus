"use client";

import { use, useCallback } from "react";
import { FormSkeleton } from "@/components/community/PostSkeleton";
import { clubApi } from "@/lib/api";
import { useLoad } from "@/lib/useLoad";
import { ManagedClub } from "../../../manage/ManagedClub";
import { ClubFailed } from "../../../../ClubFailed";
import { EventForm } from "../../../../EventForm";

export default function EditEventPage({ params }: { params: Promise<{ id: string; eventId: string }> }) {
  const { id, eventId } = use(params), { value: old, failure } = useLoad(useCallback(() => clubApi.getEvent(id, eventId), [id, eventId]));
  if (failure) return <ClubFailed failure={failure} what="행사를" />;
  return <ManagedClub id={id}>{() => (old ? <EventForm clubId={id} old={old} /> : <FormSkeleton />)}</ManagedClub>;
}
