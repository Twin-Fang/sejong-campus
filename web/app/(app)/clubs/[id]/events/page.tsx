"use client";

import { use, useCallback, useState } from "react";
import { Segment } from "@/components/Segment";
import { clubApi } from "@/lib/api";
import { List } from "../../List";
import { ListPage } from "../../ListPage";
import { EventRow } from "../../Rows";

const TIMES = [{ value: "next", label: "다가오는 행사" }, { value: "past", label: "지난 행사" }] as const;

function Events({ clubId, past }: { clubId: string; past: boolean }) {
  const load = useCallback((page: number) => clubApi.getEvents(clubId, past, page), [clubId, past]);
  return <List load={load} what="행사를" empty={past ? "끝난 행사가 여기에 모여요." : "행사가 올라오면 여기에 보여요."}>{(it) => <EventRow key={it.id} clubId={clubId} event={it} />}</List>;
}

export default function EventsPage({ params }: { params: Promise<{ id: string }> }) {
  const { id } = use(params), [time, setTime] = useState<(typeof TIMES)[number]["value"]>("next");
  return (
    <ListPage clubId={id} title="행사" place="events" create="행사 만들기">
      <Segment label="행사 고르기" options={TIMES} value={time} onChange={setTime} />
      <Events key={time} clubId={id} past={time === "past"} />
    </ListPage>
  );
}
