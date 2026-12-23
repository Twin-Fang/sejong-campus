"use client";

import Link from "next/link";
import { useState } from "react";
import { BackLink } from "@/components/BackLink";
import s from "@/components/classroom/classroom.module.css";
import { ReservationInfo } from "@/components/classroom/ReservationInfo";
import { SchoolConnect } from "@/components/classroom/SchoolConnect";
import { useSchool } from "@/components/classroom/useSchool";
import { VisitGuide } from "@/components/classroom/VisitGuide";
import { LoadFailed } from "@/components/state/AppStates";
import ui from "@/components/ui.module.css";
import { Skeleton } from "@/components/Skeleton";
import { getReservations } from "@/lib/api";
import { roomLabel, slotLabel } from "@/lib/classrooms";
import a from "../../account.module.css";

export default function ReservationsPage() {
  const { data, error, disconnected, reload } = useSchool(getReservations, "reservations");
  const [now] = useState(() => Date.now());
  if (disconnected) return <SchoolConnect onConnected={reload} />;
  if (error) return <LoadFailed title="내 예약을 불러오지 못했어요" desc={error} />;
  const when = (r: { date: string; start: string }) => r.date + r.start;
  const isOver = (r: { date: string; end: string }) => Date.parse(`${r.date}T${r.end}:00+09:00`) <= now;
  const coming = (data ?? []).filter((r) => !isOver(r)).sort((x, y) => when(x).localeCompare(when(y)));
  const past = (data ?? []).filter(isOver).sort((x, y) => when(y).localeCompare(when(x)));
  return (
    <div className={a.page}>
      <BackLink className={s.back} />
      <h1>내 예약</h1>
      {data === null ? <p className={a.none} inert><Skeleton w="70%" /></p> : coming.length === 0 ? <>
        <p className={a.sub}>강의실을 예약하면 여기에서 볼 수 있어요.</p>
        <Link href="/classrooms" className={`${ui.btn} ${ui.main} ${s.link}`}>강의실 찾기</Link>
      </> : coming.map((r) => (
        <section key={r.number} className={a.sec}>
          <p className={s.status}>{r.confirmed ? "확정됐어요" : "학교가 확인하고 있어요"}</p>
          <ReservationInfo reservation={r} />
          <div className={s.guide}><VisitGuide number={r.number} /></div>
          <p className={s.hint}>예약을 취소하려면 수업과에 알려 주세요.</p>
        </section>
      ))}
      {past.length ? (
        <section className={a.sec}>
          <details className={s.past}>
            <summary>지난 예약 {past.length}건</summary>
            <ul>{past.map((r) => <li key={r.number}><b>{roomLabel(r)}</b><small>{r.date.slice(0, 4)}년 {slotLabel(r)}</small></li>)}</ul>
          </details>
        </section>
      ) : null}
    </div>
  );
}
