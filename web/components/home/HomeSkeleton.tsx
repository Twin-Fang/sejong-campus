import Link from "next/link";
import { Icon } from "@/components/Icon";
import { Skeleton, THREE } from "@/components/Skeleton";
import sk from "@/components/Skeleton.module.css";
import h from "@/app/(app)/home.module.css";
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
          {THREE.map((i) => (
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
      {/* 넓은 화면은 한 줄에 다섯 칸까지라 열다섯 개면 세 줄이 찬다 */}
      <ul className={`${h.names} ${sk.threeRows}`} inert>
        {Array.from({ length: 15 }, (_, i) => (
          <li key={i}><button type="button"><Skeleton w="26px" h="26px" radius="full" /><Skeleton w="96px" /></button></li>
        ))}
      </ul>
    </section>
  );
}
