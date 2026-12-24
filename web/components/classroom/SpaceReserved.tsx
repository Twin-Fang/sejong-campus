"use client";

import { useState } from "react";
import a from "@/app/(app)/account.module.css";
import { Button } from "@/components/Button";
import { Dialog } from "@/components/Dialog";
import { ApiError, cancelSpace, SCHOOL_LOGIN_REQUIRED, type SpaceReservation } from "@/lib/api";
import { slotLabel } from "@/lib/classrooms";
import { gateTime, LIBRARY_URL, spaceLabel, spacePlace } from "@/lib/spaces";
import { toast } from "@/lib/toast";
import ui from "@/components/ui.module.css";
import s from "./classroom.module.css";

/** 내 예약의 스터디룸이나 S-Lounge 하나. 여기에서 취소한다. */
export function SpaceReserved({ reservation: r, onChanged }: { reservation: SpaceReservation; onChanged: () => void }) {
  const [asking, setAsking] = useState(false), [busy, setBusy] = useState(false), [error, setError] = useState("");
  async function cancel() {
    if (busy || !r.id) return;
    setBusy(true);
    setError("");
    try {
      await cancelSpace(r.id);
      toast("예약을 취소했어요");
      onChanged();
    } catch (err) {
      // 취소됐는지 모르거나 접속이 끊겼으면 다시 누르게 하지 않고 학교의 내역을 다시 읽는다
      if (err instanceof ApiError && ["CANCEL_UNCONFIRMED", "NO_SERVER", SCHOOL_LOGIN_REQUIRED].includes(err.reason)) {
        if (err.reason !== SCHOOL_LOGIN_REQUIRED) toast("취소됐는지 확인하지 못했어요. 내 예약에 남아 있는지 봐 주세요.");
        return onChanged();
      }
      setError(err instanceof ApiError ? err.message : "잠시 뒤 다시 시도해 주세요.");
      setAsking(false);
      setBusy(false);
    }
  }
  return (
    <>
      <section className={a.sec}>
        <p className={s.status}>예약했어요</p>
        <dl className={s.info}>
          <div><dt>장소</dt><dd>{spacePlace(r)}</dd></div>
          <div><dt>시간</dt><dd>{slotLabel(r)}</dd></div>
        </dl>
        <p className={s.hint}>{gateTime(r.start)}까지 모두 학술정보원 게이트를 지나 주세요. 그날 한 번이라도 출입했으면 돼요.</p>
        <p className={s.error} role="alert">{error}</p>
        {r.cancelable ? <Button className={s.wide} onClick={() => setAsking(true)}>예약 취소하기</Button> : <>
          <p className={s.hint}>이 예약은 학술정보원 홈페이지에서 취소할 수 있어요.</p>
          <a className={`${ui.btn} ${s.wide}`} href={LIBRARY_URL} target="_blank" rel="noreferrer">학술정보원에서 취소하기</a>
        </>}
      </section>
      {/* 구역의 제목 모양이 창에 섞이지 않게 밖에 둔다 */}
      <Dialog open={asking} onClose={() => setAsking(false)} title="예약을 취소할까요?" actions={<>
        <Button onClick={() => setAsking(false)}>닫기</Button>
        <Button variant="danger" disabled={busy} onClick={cancel}>{busy ? "취소하고 있어요" : "예약 취소하기"}</Button>
      </>}>{spaceLabel(r)}<br />{slotLabel(r)}<br />함께 쓰는 사람의 예약도 취소돼요.</Dialog>
    </>
  );
}
