"use client";

import Link from "next/link";
import s from "@/components/classroom/classroom.module.css";
import { OneReservation } from "@/components/classroom/OneReservation";
import { ReservationInfo } from "@/components/classroom/ReservationInfo";
import { VisitGuide } from "@/components/classroom/VisitGuide";
import ui from "@/components/ui.module.css";
import a from "../../../../account.module.css";

export default function ReservedPage() {
  return (
    <OneReservation>
      {(r) => (
        <div className={a.page}>
          <h1>{r.confirmed ? "예약이 확정됐어요" : "예약을 신청했어요"}</h1>
          <p className={a.sub}>{r.confirmed ? "이제 한 가지만 더 하면 돼요." : "학교가 확인하면 확정돼요. 그동안 할 일이 있어요."}</p>
          <section className={a.sec}><VisitGuide number={r.number} /></section>
          <section className={a.sec}>
            <h2>예약 내용</h2>
            <ReservationInfo reservation={r} />
            <Link href="/classrooms/reservations" className={`${ui.btn} ${ui.main} ${s.link}`}>내 예약 보기</Link>
          </section>
        </div>
      )}
    </OneReservation>
  );
}
