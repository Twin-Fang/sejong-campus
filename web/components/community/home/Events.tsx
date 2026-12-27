"use client";

import { EventRows, EventRowsSkeleton } from "@/components/event/EventRows";
import { SectionFailed } from "@/components/state/AppStates";
import { getEvents } from "@/lib/api";
import { EVENTS } from "@/lib/event";
import { useLoad } from "@/lib/useLoad";
import community from "../community.module.css";
import { Head } from "./Head";
import h from "./home.module.css";

const MAX = 3;

/** 신청할 수 있는 행사 몇 개. 당첨된 행사가 있으면 먼저 보인다 */
export function Events() {
  const { value, error, retry } = useLoad(getEvents), events = value ? [...value.mine.filter((it) => it.entry?.state === "WON" && !it.canceled), ...value.available].slice(0, MAX) : [];
  return (
    <section className={h.side}>
      <Head title="행사" more="모두 보기" href={EVENTS} desc={value && !events.length ? "새 행사가 올라오면 여기에 보여요" : undefined} />
      {error ? <SectionFailed className={community.none} message={`행사를 불러오지 못했어요. ${error}`} onRetry={retry} /> : !value ? <EventRowsSkeleton /> : events.length ? <EventRows events={events} now={Date.parse(value.serverTime)} /> : null}
    </section>
  );
}
