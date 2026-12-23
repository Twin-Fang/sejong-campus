import Link from "next/link";
import { Button } from "@/components/Button";
import { recordView, type CampusEvent, type HomeData } from "@/lib/api";
import { eventBuildings, eventClock, postedLabel } from "@/lib/campus";
import { interestLabel } from "@/lib/interests";
import { closesInLabel } from "@/lib/notice";
import { localDate } from "@/lib/saves";
import s from "@/app/(app)/home.module.css";

/** 오늘의 캠퍼스: 지금 진행 중인 행사와 오늘 마감하는 공지. 묶음의 첫 줄은 머리기사처럼 크게 그린다. 내용이 없는 묶음은 제목째 그리지 않는다. */
export function TodayCampus({ events, closing, failed, onPoint }: { events: CampusEvent[]; closing: HomeData["closingToday"]; failed: boolean; onPoint: (buildings: string[] | null) => void }) {
  const now = new Date(), today = localDate(now);
  return (
    <section className={s.sec} id="today">
      <h2>오늘의 캠퍼스<Link href="/map">지도에서 보기</Link></h2>
      {failed ? (
        <>
          <p className={s.none}>오늘의 소식을 다 불러오지 못했어요. 잠시 뒤 다시 시도해 주세요.</p>
          <Button variant="link" onClick={() => location.reload()}>다시 시도하기</Button>
        </>
      ) : events.length + closing.length === 0 ? <p className={s.none}>오늘은 열리는 행사와 마감이 없어요. 관심 지도에서 다가오는 행사를 볼 수 있어요.</p> : null}
      <div className={s.cols}>
        {events.length > 0 ? (
          <div>
            <h3>지금 진행 중</h3>
            {events.map((e) => {
              const names = eventBuildings(e), [big, small] = eventClock(e, today);
              // 줄에 마우스를 올리거나 초점을 주면 지도에서 그 행사가 열리는 건물만 남는다
              const on = () => onPoint(names), off = () => onPoint(null);
              return (
                <a key={e.id} className={s.row} href={e.url} target="_blank" rel="noopener noreferrer" onClick={() => recordView(e.id)} onPointerEnter={on} onPointerLeave={off} onFocus={on} onBlur={off}>
                  <b>{big}{small ? <small>{small}</small> : null}</b>
                  <span>{e.title}<small>{[e.building.name, ...e.alsoAt.map((b) => `${b.name}에서도 열림`), ...(e.timeKnown ? [] : [postedLabel(e.postedAt)])].join(" · ")}</small></span>
                </a>
              );
            })}
          </div>
        ) : null}
        {closing.length > 0 ? (
          <div>
            <h3>오늘 마감</h3>
            {closing.map((d) => {
              // 실제 마감 시각이 있을 때만 시각과 남은 시간을 적는다
              const tail = [d.saved ? "저장한 공지" : d.mine ? `내 관심: ${interestLabel(d.category)}` : interestLabel(d.category), d.saved ? closesInLabel(d.applyEndTime, now) : ""].filter(Boolean).join(" · ");
              return (
                <Link key={d.id} className={s.row} href={`/notices/${d.id}`}>
                  {d.applyEndTime ? <b>오늘<small>{d.applyEndTime}까지</small></b> : <b>오늘까지</b>}
                  <span>{d.title}<small>{tail}</small></span>
                </Link>
              );
            })}
          </div>
        ) : null}
      </div>
    </section>
  );
}
