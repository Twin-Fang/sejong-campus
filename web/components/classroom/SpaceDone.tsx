import Link from "next/link";
import a from "@/app/(app)/account.module.css";
import ui from "@/components/ui.module.css";
import type { Companion, SpaceReservation } from "@/lib/api";
import { slotLabel } from "@/lib/classrooms";
import { gateTime, spaceLabel, spacePlace, SPACES } from "@/lib/spaces";
import s from "./classroom.module.css";

/** 예약한 뒤 지킬 일. 함께 쓰는 사람은 방금 적은 것을 그대로 보인다. */
export function SpaceDone({ reservation: r, companions }: { reservation: SpaceReservation; companions: Companion[] }) {
  return (
    <div className={a.page}>
      <h1>예약했어요</h1>
      <p className={a.sub}>이제 한 가지만 지키면 돼요.</p>
      <section className={a.sec}>
        <h2>{gateTime(r.start)}까지 모두 게이트를 지나 주세요</h2>
        <ol className={s.visit}>
          <li><div>학술정보원 게이트를 지나요<small>함께 쓰는 모두가 지나야 해요. 그날 한 번이라도 출입했으면 돼요.</small></div></li>
          <li><div>{SPACES[r.kind].floor}층 {spaceLabel(r)}에 들어가요<small>{r.start}부터 {r.end}까지 쓸 수 있어요.</small></div></li>
        </ol>
        <p className={s.hint}>지키지 않으면 내역에 예약부도로 남아요.</p>
      </section>
      <section className={a.sec}>
        <h2>예약 내용</h2>
        <dl className={s.info}>
          <div><dt>장소</dt><dd>{spacePlace(r)}</dd></div>
          <div><dt>시간</dt><dd>{slotLabel(r)}</dd></div>
          <div><dt>인원</dt><dd>{companions.length + 1}명 (나, {companions.map((c) => c.name).join(", ")})</dd></div>
        </dl>
        <Link href="/classrooms/reservations" className={`${ui.btn} ${ui.main} ${s.link}`}>내 예약 보기</Link>
      </section>
    </div>
  );
}
