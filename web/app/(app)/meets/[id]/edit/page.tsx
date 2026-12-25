"use client";

import { use, useCallback } from "react";
import { useGoBack } from "@/components/BackLink";
import { MeetForm } from "@/components/meet/MeetForm";
import { LoadFailed, Missing } from "@/components/state/AppStates";
import { ApiError, getMeet, putMeet } from "@/lib/api";
import { MEETS } from "@/lib/meet";
import { toast } from "@/lib/toast";
import { useLoad } from "@/lib/useLoad";

/** 약속 고치기. 만든 사람만 연다 */
export default function EditMeetPage({ params }: { params: Promise<{ id: string }> }) {
  const { id } = use(params), { value: meet, error, failure } = useLoad(useCallback(() => getMeet(id), [id])), home = `${MEETS}/${id}`, goBack = useGoBack(home);
  if (failure instanceof ApiError && (failure.status === 404 || failure.status === 400) || (meet && !meet.creator)) return <Missing title="약속을 찾지 못했어요" />;
  if (error) return <LoadFailed title="약속을 불러오지 못했어요" desc={error} />;
  if (!meet) return null;
  return (
    <MeetForm title="약속 고치기" home={home} submit="저장하기" nameOnly={meet.confirmed !== null}
      initial={{ name: meet.name, dates: meet.dates, startTime: meet.startTime, endTime: meet.endTime }}
      onSubmit={async (body) => { await putMeet(id, body); toast("약속을 고쳤어요"); goBack(); }} />
  );
}
