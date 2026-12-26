"use client";

import { use } from "react";
import { ManagedClub } from "../../manage/ManagedClub";
import { EventForm } from "../../../EventForm";

export default function NewEventPage({ params }: { params: Promise<{ id: string }> }) {
  const { id } = use(params);
  return <ManagedClub id={id}>{() => <EventForm clubId={id} />}</ManagedClub>;
}
