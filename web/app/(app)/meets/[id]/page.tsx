"use client";

import { useMediaQuery } from "@mantine/hooks";
import { use } from "react";
import { useGoBack } from "@/components/BackLink";
import c from "@/components/community/community.module.css";
import { Icon } from "@/components/Icon";
import { MeetDone } from "@/components/meet/MeetDone";
import { MeetMenu } from "@/components/meet/MeetMenu";
import { MeetRoom } from "@/components/meet/MeetRoom";
import s from "@/components/meet/meet.module.css";
import { useAskLeave } from "@/components/meet/useAskLeave";
import { Skeleton, Waiting } from "@/components/Skeleton";
import { LoadFailed, Missing } from "@/components/state/AppStates";
import { reasonOf } from "@/lib/community";
import { MEETS } from "@/lib/meet";
import { useMeet } from "@/lib/useMeet";

/** 약속 방 */
export default function MeetPage({ params }: { params: Promise<{ id: string }> }) {
  const { id } = use(params), wide = useMediaQuery("(min-width: 761px)", true, { getInitialValueInEffect: false }), state = useMeet(id, wide), goBack = useGoBack(MEETS);
  const { ask, dialog } = useAskLeave(state.draft !== null, "저장하지 않고 나갈까요?", "칠한 시간이 사라져요.");
  // 넓은 화면은 바로 저장하므로 저장하지 못했을 때만 묻는다
  const move = (go: () => void) => (wide && !state.problem ? go() : ask(go));
  const { meet } = state;
  if (state.gone) return <Missing title="약속을 찾지 못했어요" />;
  if (state.failure) return <LoadFailed title="약속을 불러오지 못했어요" desc={reasonOf(state.failure)} />;
  return (
    <div className={s.page}>
      <button type="button" className={`${c.back} hit`} onClick={() => move(goBack)}><Icon name="arrow" />뒤로</button>
      {meet ? (
        <>
          <div className={s.head}><h1>{meet.name}</h1><MeetMenu meet={meet} onMove={move} /></div>
          {meet.confirmed ? <MeetDone meet={meet} time={meet.confirmed} onReopen={state.refresh} /> : <MeetRoom meet={meet} state={state} wide={wide} />}
        </>
      ) : <Waiting><div className={s.head}><h1><Skeleton w="8em" /></h1></div><Skeleton h="480px" radius="16" style={{ marginTop: 24 }} /></Waiting>}
      {dialog}
    </div>
  );
}
