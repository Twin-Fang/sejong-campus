"use client";

import { use } from "react";
import { ManagedClub } from "../../manage/ManagedClub";
import { PollForm } from "../../../PollForm";

export default function NewPollPage({ params }: { params: Promise<{ id: string }> }) {
  const { id } = use(params);
  return <ManagedClub id={id}>{() => <PollForm clubId={id} />}</ManagedClub>;
}
