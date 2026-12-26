"use client";

import { BackLink } from "@/components/BackLink";
import c from "@/components/community/community.module.css";
import s from "@/components/event/event.module.css";
import { PagedEvents } from "@/components/event/PagedEvents";
import { getPastEvents } from "@/lib/api";
import { EVENTS } from "@/lib/event";

export default function PastEventsPage() {
  return (
    <div className={s.page}>
      <BackLink className={`${c.back} hit`} label="행사" home={EVENTS} />
      <h1>지난 행사</h1>
      <PagedEvents load={getPastEvents} empty="행사가 끝나면 여기에 모여요." />
    </div>
  );
}
