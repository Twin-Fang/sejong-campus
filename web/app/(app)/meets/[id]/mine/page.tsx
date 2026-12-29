"use client";

import { useRouter } from "next/navigation";
import { use, useEffect, useState } from "react";
import { useGoBack } from "@/components/BackLink";
import c from "@/components/community/community.module.css";
import { Icon } from "@/components/Icon";
import { useAskLeave } from "@/components/LeaveGuard";
import { MeetPaint } from "@/components/meet/MeetPaint";
import s from "@/components/meet/meet.module.css";
import { Skeleton, Waiting } from "@/components/Skeleton";
import { LoadFailed, Missing } from "@/components/state/AppStates";
import { reasonOf } from "@/lib/community";
import { MEETS } from "@/lib/meet";
import { useMeet } from "@/lib/useMeet";

/** 약속에서 내가 되는 시간 고치기. 저장하면 약속 방으로 돌아간다 */
export default function MyMeetTimePage({ params }: { params: Promise<{ id: string }> }) {
  const { id } = use(params), home = `${MEETS}/${id}`, router = useRouter(), state = useMeet(id), goBack = useGoBack(home), { meet } = state, [done, setDone] = useState(false);
  const { ask, dialog } = useAskLeave(state.draft !== null && !state.failure, "저장하지 않고 나갈까요?", "칠한 시간이 사라져요.");
  const confirmed = !!meet?.confirmed;
  // 시간을 정한 약속은 고칠 수 없다
  useEffect(() => { if (confirmed) router.replace(home); }, [confirmed, home, router]);
  // 저장한 것이 화면에 반영된 뒤에 돌아가야 나갈지 묻지 않는다
  useEffect(() => { if (done) goBack(); }, [done]); // eslint-disable-line react-hooks/exhaustive-deps -- 저장했을 때 한 번만 돌아간다
  if (state.gone) return <Missing title="약속을 찾지 못했어요" />;
  if (state.failure) return <LoadFailed title="약속을 불러오지 못했어요" desc={reasonOf(state.failure)} />;
  return (
    <div className={s.page}>
      <button type="button" className={`${c.back} hit`} onClick={() => ask(goBack)}><Icon name="arrow" />{meet?.name ?? "뒤로"}</button>
      {meet && !confirmed ? <MeetPaint meet={meet} state={state} onSaved={() => setDone(true)} /> : <Waiting><Skeleton h="480px" radius="16" style={{ marginTop: 24 }} /></Waiting>}
      {dialog}
    </div>
  );
}
