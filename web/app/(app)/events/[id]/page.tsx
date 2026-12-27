"use client";

import Link from "next/link";
import { use, useState } from "react";
import { BackLink } from "@/components/BackLink";
import { Button } from "@/components/Button";
import c from "@/components/community/community.module.css";
import { Dialog } from "@/components/Dialog";
import { ApplyDock, isApplying } from "@/components/event/ApplyDock";
import s from "@/components/event/event.module.css";
import { Facts } from "@/components/event/Facts";
import { Pass } from "@/components/event/Pass";
import { StatePanel } from "@/components/event/StatePanel";
import { FactsSkeleton, Skeleton, Waiting } from "@/components/Skeleton";
import { LoadFailed, Missing } from "@/components/state/AppStates";
import ui from "@/components/ui.module.css";
import { ApiError, cancelEntry, setEventAlarm } from "@/lib/api";
import { reasonOf } from "@/lib/community";
import { EVENTS, shortAt } from "@/lib/event";
import { toast } from "@/lib/toast";
import { useEvent } from "@/lib/useEvent";

/** 행사 하나. 여는 시각까지 기다리고, 신청하고, 결과와 당첨 화면을 본다. 화면이 바뀔 때 새로 받을 코드가 없게 모두 한 번에 받는다 */
export default function EventPage({ params }: { params: Promise<{ id: string }> }) {
  const { id } = use(params), { event, now, failure, applying, problem, apply, change, refresh } = useEvent(id);
  // 방금 당첨됐으면 순번을 먼저 보이고 누를 때 QR을 받는다. 여는 순간 요청이 두 배로 늘지 않는다
  const [fresh, setFresh] = useState(false), [leaving, setLeaving] = useState(false), [busy, setBusy] = useState(false);
  if (failure instanceof ApiError && (failure.status === 404 || failure.status === 400)) return <Missing title="행사를 찾지 못했어요" />;
  if (failure) return <LoadFailed title="행사를 불러오지 못했어요" desc={reasonOf(failure)} />;
  const back = <BackLink className={`${c.back} hit`} label="행사" home={EVENTS} />;
  if (!event) {
    return (
      <div className={`${s.page} ${s.tall}`}>
        {back}
        <Waiting><div className={s.detail}><div className={s.title}><p><Skeleton w="8em" /></p><h1><Skeleton w="70%" /></h1></div><div className={s.panel}><p><Skeleton w="7em" /></p><p className={s.big}><Skeleton w="60%" /></p></div><div className={s.info}><FactsSkeleton className={s.facts} count={4} /></div></div></Waiting>
      </div>
    );
  }
  const { entry } = event, won = entry?.state === "WON", ended = Date.parse(event.receiveEndsAt) <= now, open = !ended && !event.canceled;
  async function leave() {
    setBusy(true);
    if (await change(() => cancelEntry(id))) toast("신청을 취소했어요", "undone");
    setBusy(false);
    setLeaving(false);
  }
  const dialog = (
    <Dialog open={leaving} onClose={() => setLeaving(false)} title={won ? "못 가게 됐어요?" : "신청을 취소할까요?"} actions={<><Button onClick={() => setLeaving(false)}>닫기</Button><Button variant="danger" disabled={busy} onClick={() => void leave()}>신청 취소하기</Button></>}>
      {won ? "신청을 취소하면 자리는 다음 순번에게 가요. 이 행사에 다시 신청할 수는 없어요." : "취소하면 이 행사에 다시 신청할 수 없어요."}
    </Dialog>
  );
  if (won && !fresh && open) {
    const late = entry.receiveBy !== null && Date.parse(entry.receiveBy) < now;
    return (
      <div className={`${s.page} ${s.tall}`}>
        {back}
        <div className={s.won}>
          <Pass event={event} now={now} onGone={refresh} />
          <div className={s.guide}>
            <h2>현장에서 이 화면을 보여 주세요</h2>
            <Facts event={event} now={now} />
            <p className={s.note}>{!entry.receiveBy ? "받는 시간이 끝나기 전에 와 주세요." : late ? "정한 시간이 지났어요. 아직 다음 순번에게 넘기지 않았으면 받을 수 있어요." : `${shortAt(entry.receiveBy, now)}까지 오지 않으면 다음 순번에게 넘어가요.`}</p>
            <Button className={s.btn} onClick={() => setLeaving(true)}>못 가게 됐어요</Button>
          </div>
        </div>
        {dialog}
      </div>
    );
  }
  return (
    <div className={`${s.page} ${s.tall}`}>
      {back}
      <div className={s.detail}>
        <div className={s.title}><p>{event.hostName} · {event.methodLabel}</p><h1>{event.name}</h1></div>
        <StatePanel event={event} now={now} />
        <div className={s.info}><Facts event={event} now={now} full />{event.description ? <p className={s.about}>{event.description}</p> : null}</div>
        <div className={s.dock}>
          {won && open ? <Button variant="main" onClick={() => setFresh(false)}>당첨 화면 보기</Button>
            : isApplying(event, now) ? <ApplyDock event={event} now={now} applying={applying} problem={problem} onApply={() => { setFresh(true); void apply(); }} onAlarm={(on) => change(() => setEventAlarm(id, on))} />
            : (entry?.state === "WAITING" || entry?.state === "APPLIED") && open ? <Button className={s.btn} onClick={() => setLeaving(true)}>{entry.state === "WAITING" ? "그만 기다리기" : "신청 취소하기"}</Button>
            : <Link href={EVENTS} className={`${ui.btn} ${s.btn}`}>다른 행사 보기</Link>}
        </div>
      </div>
      {dialog}
    </div>
  );
}
