"use client";

import Link from "next/link";
import { use, useCallback, useEffect, useState } from "react";
import { BackLink } from "@/components/BackLink";
import { Button } from "@/components/Button";
import c from "@/components/community/community.module.css";
import { Dialog } from "@/components/Dialog";
import s from "@/components/event/event.module.css";
import { People } from "@/components/event/People";
import { Skeleton, Waiting } from "@/components/Skeleton";
import { LoadFailed, Missing } from "@/components/state/AppStates";
import ui from "@/components/ui.module.css";
import { ApiError, cancelEvent, eventPeopleFileUrl, getEventStatus, passEventSeats, type EventStatus } from "@/lib/api";
import { attempt, reasonOf } from "@/lib/community";
import { EVENTS, people, stageOf } from "@/lib/event";
import { toast } from "@/lib/toast";

const POLL_MS = 10_000;

/** 신청 현황. 보고 있는 동안에만 다시 읽는다. 보는 사람이 운영진 몇 명뿐이라 신청을 받는 데 부담이 되지 않는다 */
function useStatus(id: string) {
  const [status, setStatus] = useState<EventStatus | null>(null), [failure, setFailure] = useState<unknown>(null);
  const refresh = useCallback(() => getEventStatus(id).then((it) => { setStatus(it); setFailure(null); }, setFailure), [id]);
  useEffect(() => {
    void refresh();
    const again = () => { if (document.visibilityState === "visible") void refresh(); };
    const timer = setInterval(again, POLL_MS);
    document.addEventListener("visibilitychange", again);
    return () => { clearInterval(timer); document.removeEventListener("visibilitychange", again); };
  }, [refresh]);
  return { status, failure, refresh };
}

/** "늦은 2명과 빈자리 1개를" */
const seatsText = ({ late, openSeats }: EventStatus) => (late && openSeats ? `늦은 ${late}명과 빈자리 ${openSeats}개를` : late ? `늦은 ${late}명을` : `빈자리 ${openSeats}개를`);

/** 운영진의 신청 현황과 현장 확인 */
export default function ManageEventPage({ params }: { params: Promise<{ id: string }> }) {
  const { id } = use(params), { status, failure, refresh } = useStatus(id), [asking, setAsking] = useState<"pass" | "cancel" | null>(null), [busy, setBusy] = useState(false), [version, setVersion] = useState(0);
  const back = <BackLink className={`${c.back} hit`} label="행사" home={EVENTS} />;
  if (!status) {
    if (failure instanceof ApiError && [400, 403, 404].includes(failure.status)) return <Missing title={failure.status === 403 ? "이 행사를 맡은 운영진만 볼 수 있어요" : "행사를 찾지 못했어요"} />;
    if (failure) return <LoadFailed title="신청 현황을 불러오지 못했어요" desc={reasonOf(failure)} />;
    return <div className={s.page}>{back}<Waiting><div className={s.head}><h1><Skeleton w="50%" /></h1></div><Skeleton h="8px" /></Waiting></div>;
  }
  const { event, applied, received, notArrived, waiting, passable } = status, now = Date.parse(status.serverTime), over = event.canceled || Date.parse(event.receiveEndsAt) <= now;
  const close = () => setAsking(null);
  async function run(work: () => Promise<void>) {
    setBusy(true);
    await attempt(work);
    await refresh();
    setVersion((it) => it + 1);
    setBusy(false);
    close();
  }
  const pass = () => run(async () => { const { promoted } = await passEventSeats(id); toast(`다음 순번 ${promoted}명에게 알렸어요`); });
  const cancel = () => run(async () => { await cancelEvent(id); toast("행사를 취소했어요", "undone"); });
  return (
    <div className={s.page}>
      {back}
      <p className={s.fixed}>{event.name} · {stageOf(event, now)}</p>
      <div className={s.head}>
        <h1>{people(event.capacity)} 중 <span className={s.brand}>{people(received)}</span>이 받았어요</h1>
        <div className={s.acts}>
          <a href={eventPeopleFileUrl(id)} className={`${ui.btn} ${s.btn}`}>명단 받기</a>
          {over ? null : <Link href={`${EVENTS}/${id}/edit`} className={`${ui.btn} ${s.btn}`}>행사 고치기</Link>}
        </div>
      </div>
      <div className={s.meter} aria-hidden="true"><i style={{ width: `${Math.min(100, (received / event.capacity) * 100)}%` }} /></div>
      <div className={s.board}>
        <section aria-label="신청 현황">
          <dl className={s.nums}>{([["신청", applied], ["아직 안 옴", notArrived], ["다음 순번", waiting]] as const).map(([name, count]) => <div key={name}><dt>{name}</dt><dd>{count.toLocaleString("ko-KR")}</dd></div>)}</dl>
          {passable && !over ? <div className={s.seats}><p>{seatsText(status)} 다음 순번에게 넘기기<small>지금 넘기면 {passable}명이 새로 받을 수 있어요</small></p><Button className={s.btn} onClick={() => setAsking("pass")}>넘기기</Button></div> : null}
          {over ? null : <Button variant="link" className={s.end} onClick={() => setAsking("cancel")}>행사 취소하기</Button>}
        </section>
        <People version={version} eventId={id} closed={event.canceled} onDone={() => void refresh()} />
      </div>
      <Dialog open={asking === "pass"} onClose={close} title={`다음 순번 ${passable}명에게 넘길까요?`} actions={<><Button onClick={close}>닫기</Button><Button variant="danger" disabled={busy} onClick={() => void pass()}>넘기기</Button></>}>
        {status.late ? "늦은 사람은 더 받을 수 없어요. " : ""}새로 받는 사람에게 10분 안에 오라고 알려요.
      </Dialog>
      <Dialog open={asking === "cancel"} onClose={close} title="행사를 취소할까요?" actions={<><Button onClick={close}>닫기</Button><Button variant="danger" disabled={busy} onClick={() => void cancel()}>행사 취소하기</Button></>}>
        신청한 학생에게 알려요. 취소하면 되돌릴 수 없어요.
      </Dialog>
    </div>
  );
}
