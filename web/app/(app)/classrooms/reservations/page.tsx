"use client";

import Link from "next/link";
import { useState } from "react";
import { BackLink } from "@/components/BackLink";
import s from "@/components/classroom/classroom.module.css";
import { PermitAlarm } from "@/components/classroom/PermitAlarm";
import { ReservationInfo } from "@/components/classroom/ReservationInfo";
import { SchoolConnect } from "@/components/classroom/SchoolConnect";
import { SpaceReserved } from "@/components/classroom/SpaceReserved";
import { useSchool } from "@/components/classroom/useSchool";
import { VisitGuide } from "@/components/classroom/VisitGuide";
import { LoadFailed, SectionFailed } from "@/components/state/AppStates";
import ui from "@/components/ui.module.css";
import { Skeleton } from "@/components/Skeleton";
import { getReservations, getSpaceReservations, type SpaceReservation } from "@/lib/api";
import { roomLabel, slotLabel } from "@/lib/classrooms";
import { LIBRARY_URL, spaceLabel } from "@/lib/spaces";
import { useToday } from "@/lib/useTodoDay";
import a from "../../account.module.css";

const ENDED: Record<SpaceReservation["status"], string> = { RESERVED: "", USED: "다 썼어요", CANCELED: "취소했어요", NO_SHOW: "예약부도" };

export default function ReservationsPage() {
  // 강의실은 수업과, 스터디룸과 S-Lounge는 학술정보원의 내역이라 따로 읽는다. 한쪽을 못 읽어도 다른 쪽은 보인다
  const classrooms = useSchool(getReservations, "reservations"), spaces = useSchool(getSpaceReservations, "spaces");
  const [now] = useState(() => Date.now()), today = useToday();
  if (classrooms.disconnected || spaces.disconnected) return <SchoolConnect head={<BackLink className={s.back} />} onConnected={() => { classrooms.reload(); spaces.reload(); }} />;
  if (classrooms.error && spaces.error) return <LoadFailed title="내 예약을 불러오지 못했어요" desc={classrooms.error} />;
  const when = (r: { date: string; start: string }) => r.date + r.start;
  const isOver = (r: { date: string; end: string }) => Date.parse(`${r.date}T${r.end}:00+09:00`) <= now;
  const isPast = (r: SpaceReservation) => r.status !== "RESERVED" || isOver(r);
  const loading = classrooms.loading || spaces.loading, failed = [{ name: "강의실", ...classrooms }, { name: "스터디룸과 S-Lounge", ...spaces }].filter((it) => it.error);
  const coming = [
    ...(classrooms.data ?? []).filter((r) => !isOver(r)).map((r) => ({ at: when(r), view: (
      <section key={r.number} className={a.sec}>
        <p className={s.status}>{r.confirmed ? "확정됐어요" : "학교가 확인하고 있어요"}</p>
        <ReservationInfo reservation={r} />
        <div className={s.guide}><VisitGuide number={r.number} /></div>
        <p className={s.hint}>예약을 취소하려면 수업과에 알려 주세요.</p>
      </section>
    ) })),
    ...(spaces.data?.reservations ?? []).filter((r) => !isPast(r)).map((r) => ({ at: when(r), view: <SpaceReserved key={r.kind + r.room + when(r)} reservation={r} onChanged={spaces.reload} /> })),
  ].sort((x, y) => x.at.localeCompare(y.at));
  const past = [
    ...(classrooms.data ?? []).filter(isOver).map((r) => ({ ...r, key: r.number, name: roomLabel(r), ended: "" })),
    ...(spaces.data?.reservations ?? []).filter(isPast).map((r, i) => ({ ...r, key: `space-${i}`, name: spaceLabel(r), ended: ENDED[r.status] })),
  ].sort((x, y) => when(y).localeCompare(when(x)));
  return (
    <div className={a.page}>
      <BackLink className={s.back} />
      <h1>내 예약</h1>
      {classrooms.data?.some((r) => r.date === today && !isOver(r)) ? (
        <div className={s.today}><b>오늘은 사용허가서를 꼭 가져가 주세요</b>수업과에서 작성한 종이예요. 아직 작성하지 않았다면 학생회관 2층 수업과에 먼저 들러 주세요.</div>
      ) : null}
      {failed.map((it) => <SectionFailed key={it.name} wide message={`${it.name} 예약을 불러오지 못했어요. ${it.error}`} onRetry={it.reload} />)}
      {spaces.data?.incomplete ? <div role="alert"><p className={a.none}>스터디룸과 S-Lounge 예약 중에 여기에서 보여 드리지 못한 것이 있어요. 학술정보원 홈페이지에서 확인해 주세요.</p><a className={`${ui.btn} ${s.wide}`} href={LIBRARY_URL} target="_blank" rel="noreferrer">학술정보원에서 확인하기</a></div> : null}
      {loading ? <p className={a.none} inert><Skeleton w="70%" /></p> : coming.length === 0 && !failed.length && !spaces.data?.incomplete ? <>
        <p className={a.sub}>공간을 예약하면 여기에서 볼 수 있어요.</p>
        <Link href="/classrooms" className={`${ui.btn} ${ui.main} ${s.link}`}>공간 찾기</Link>
      </> : coming.map((it) => it.view)}
      {classrooms.data?.some((r) => !isOver(r)) ? <section className={a.sec}><PermitAlarm /></section> : null}
      {past.length ? (
        <section className={a.sec}>
          <details className={s.past}>
            <summary>지난 예약 {past.length}건</summary>
            <ul>{past.map((r) => <li key={r.key}><div><b>{r.name}</b><small>{r.date.slice(0, 4)}년 {slotLabel(r)}</small></div><em>{r.ended}</em></li>)}</ul>
          </details>
        </section>
      ) : null}
    </div>
  );
}
