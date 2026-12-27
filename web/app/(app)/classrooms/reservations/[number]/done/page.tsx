"use client";

import Link from "next/link";
import s from "@/components/classroom/classroom.module.css";
import { OneReservation } from "@/components/classroom/OneReservation";
import { VisitGuide } from "@/components/classroom/VisitGuide";
import { Icon } from "@/components/Icon";
import ui from "@/components/ui.module.css";
import { roomLabel, slotLabel } from "@/lib/classrooms";
import a from "../../../../account.module.css";

export default function ReservedPage() {
  return (
    <OneReservation>
      {(r) => (
        <div className={a.page}>
          <h1>{r.confirmed ? "예약이 확정됐어요" : "예약을 신청했어요"}</h1>
          <p className={a.sub}>{r.confirmed ? "이제 사용허가서만 준비하면 돼요." : "학교가 확인하면 확정돼요. 그동안 할 일이 있어요."}</p>
          <div className={s.booked}>
            <strong>{slotLabel(r)}</strong>
            <p>{roomLabel(r)} · {r.people}명</p>
            <Link href={`/map?building=${encodeURIComponent(r.building)}`}>지도에서 위치 보기<Icon name="next" size={16} /></Link>
          </div>
          <section className={a.sec}>
            <VisitGuide number={r.number} />
            <Link href="/classrooms/reservations" className={`${ui.btn} ${ui.main} ${s.link}`}>내 예약 보기</Link>
          </section>
        </div>
      )}
    </OneReservation>
  );
}
