"use client";

import Link from "next/link";
import { EventRows, EventRowsSkeleton } from "@/components/event/EventRows";
import s from "@/components/event/event.module.css";
import { PagedEvents } from "@/components/event/PagedEvents";
import { Icon } from "@/components/Icon";
import { LoadFailed } from "@/components/state/AppStates";
import ui from "@/components/ui.module.css";
import { getEventOptions, getEvents, getHostedEvents } from "@/lib/api";
import { EVENTS } from "@/lib/event";
import { useLoad } from "@/lib/useLoad";

/** 행사 목록. 휴대폰은 내가 신청한 것을 먼저, 넓은 화면은 오른쪽에 보인다. 행사를 맡은 학생에게는 올리기와 맡은 행사도 보인다 */
export default function EventsPage() {
  const { value, error } = useLoad(getEvents), { value: options } = useLoad(getEventOptions);
  if (error) return <LoadFailed title="행사를 불러오지 못했어요" desc={error} />;
  const now = value ? Date.parse(value.serverTime) : 0;
  return (
    <div className={s.page}>
      <div className={s.head}><h1>행사</h1>{options?.hosts.length ? <Link href={`${EVENTS}/new`} className={`${ui.btn} ${s.btn}`}>행사 올리기</Link> : null}</div>
      <div className={s.lists}>
        <section data-empty={value?.mine.length ? undefined : ""}>
          <h2>내가 신청한 행사</h2>
          {!value ? <EventRowsSkeleton /> : value.mine.length ? <EventRows events={value.mine} now={now} /> : <p className={s.note}>행사를 신청하면 여기에서 결과를 볼 수 있어요.</p>}
        </section>
        <section>
          <h2>신청할 수 있는 행사</h2>
          {!value ? <EventRowsSkeleton /> : value.available.length ? <EventRows events={value.available} now={now} /> : <p className={s.note}>새 행사가 올라오면 여기에 보여요.</p>}
        </section>
        {options?.hosts.length ? <section><h2>맡은 행사</h2><PagedEvents load={getHostedEvents} hosted empty="행사를 올리면 여기에서 신청 현황을 볼 수 있어요." /></section> : null}
      </div>
      <Link href={`${EVENTS}/past`} className={`${s.past} hit`}>지난 행사<Icon name="next" size={20} /></Link>
    </div>
  );
}
