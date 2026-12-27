"use client";

import { use } from "react";
import { ManagedClub } from "../../manage/ManagedClub";
import { NoticeForm } from "../../../NoticeForm";

export default function NewNoticePage({ params }: { params: Promise<{ id: string }> }) {
  const { id } = use(params);
  return <ManagedClub id={id}>{() => <NoticeForm clubId={id} />}</ManagedClub>;
}
