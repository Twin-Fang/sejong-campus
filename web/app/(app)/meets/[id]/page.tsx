"use client";

import { use } from "react";
import { useGoBack } from "@/components/BackLink";
import c from "@/components/community/community.module.css";
import { Icon } from "@/components/Icon";
import { useAskLeave } from "@/components/LeaveGuard";
import { MeetDone } from "@/components/meet/MeetDone";
import { MeetMenu } from "@/components/meet/MeetMenu";
import { MeetPaint } from "@/components/meet/MeetPaint";
import { MeetRoom } from "@/components/meet/MeetRoom";
import s from "@/components/meet/meet.module.css";
import { Skeleton, Waiting } from "@/components/Skeleton";
import { LoadFailed, Missing } from "@/components/state/AppStates";
import { reasonOf } from "@/lib/community";
import { MEETS } from "@/lib/meet";
import { useMeet } from "@/lib/useMeet";

/** 약속 방. 아직 내 시간을 고르지 않았으면 칠하는 것부터 보인다 */
export default function MeetPage({ params }: { params: Promise<{ id: string }> }) {
  const { id } = use(params), state = useMeet(id), goBack = useGoBack(MEETS), { meet } = state;
  const { ask, dialog } = useAskLeave(state.draft !== null && !state.failure, "저장하지 않고 나갈까요?", "칠한 시간이 사라져요.");
  if (state.gone) return <Missing title="약속을 찾지 못했어요" />;
  if (state.failure) return <LoadFailed title="약속을 불러오지 못했어요" desc={reasonOf(state.failure)} />;
  return (
    <div className={s.page}>
      <button type="button" className={`${c.back} hit`} onClick={() => ask(goBack)}><Icon name="arrow" />뒤로</button>
      {meet ? (
        <>
          <div className={s.head}><h1>{meet.name}</h1><MeetMenu meet={meet} onMove={ask} /></div>
          {meet.confirmed ? <MeetDone meet={meet} time={meet.confirmed} onReopen={state.refresh} /> : state.responded ? <MeetRoom meet={meet} refresh={state.refresh} /> : <MeetPaint meet={meet} state={state} />}
        </>
      ) : <Waiting><div className={s.head}><h1><Skeleton w="8em" /></h1></div><Skeleton h="480px" radius="16" style={{ marginTop: 24 }} /></Waiting>}
      {dialog}
    </div>
  );
}
