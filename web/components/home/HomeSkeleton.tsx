import Link from "next/link";
import { Icon } from "@/components/Icon";
import { Skeleton, THREE } from "@/components/Skeleton";
import h from "@/app/(app)/home.module.css";
import { ROWS } from "@/lib/buildings";
import c from "./calendar.module.css";

// 홈의 구역이 자료를 받기 전의 모습. 실제 구역의 모양 값을 그대로 써서 바뀔 때 크게 밀리지 않는다.

export function TodaySkeleton() {
  return (
    <section className={h.sec} id="today">
      <h2>오늘의 캠퍼스<Link href="/map">지도에서 보기</Link></h2>
      <div className={h.cols} inert>
        {[0, 1].map((col) => (
          <div key={col}>
            <h3><Skeleton w="6em" /></h3>
            {THREE.map((i) => (
              <div key={i} className={h.row}>
                <b><Skeleton w="2.6em" />{i > 0 ? <small><Skeleton w="4em" /></small> : null}</b>
                <span><Skeleton w="80%" /><small><Skeleton w="50%" /></small></span>
              </div>
            ))}
          </div>
        ))}
      </div>
    </section>
  );
}

// 한 달 일정은 2~9건에 저장한 마감이 더해진다. 가장 긴 달에 맞춘다
const MONTH_ROWS = Array.from({ length: 10 }, (_, i) => i);

export function CalendarSkeleton() {
  return (
    <section className={h.sec} id="calendar">
      <h2>학사일정</h2>
      <div inert>
        <div className={c.top}>
          <button type="button" aria-label="이전 달" disabled><Icon name="arrow" /></button>
          <h3><Skeleton w="6em" /></h3>
          <button type="button" aria-label="다음 달" disabled><Icon name="arrow" /></button>
        </div>
        <div className={c.months}>
          {[0, 1, 2, 3, 4, 5].map((i) => <Skeleton key={i} w="56px" h="34px" radius="full" />)}
        </div>
        <ul className={c.list}>
          {MONTH_ROWS.map((i) => (
            <li key={i}>
              <time><Skeleton w="11em" /></time>
              <strong><Skeleton w="60%" /></strong>
              <small><Skeleton w="64px" /></small>
            </li>
          ))}
        </ul>
      </div>
    </section>
  );
}

export function BuildingsSkeleton() {
  return (
    <section className={h.sec} id="buildings">
      <h2>캠퍼스 건물<Link href="/map">지도에서 보기</Link></h2>
      {/* 건물 이름은 앱에 든 고정 자료라 몇 칸이 올지 미리 안다 */}
      <ul className={h.names} inert>
        {ROWS.filter((b) => b.name).map((b) => (
          <li key={b.name}><button type="button"><Skeleton w="26px" h="26px" radius="full" /><Skeleton w="96px" /></button></li>
        ))}
      </ul>
    </section>
  );
}
