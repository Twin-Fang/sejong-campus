import type { Reservation } from "@/lib/api";
import { roomLabel, slotLabel } from "@/lib/classrooms";
import s from "./classroom.module.css";

export function ReservationInfo({ reservation: r }: { reservation: Reservation }) {
  return (
    <dl className={s.info}>
      <div><dt>강의실</dt><dd>{roomLabel(r)}</dd></div>
      <div><dt>시간</dt><dd>{slotLabel(r)}</dd></div>
      <div><dt>인원</dt><dd>{r.people}명</dd></div>
    </dl>
  );
}
