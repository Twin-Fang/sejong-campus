"use client";

import { use, useCallback } from "react";
import { useGoBack } from "@/components/BackLink";
import { EventForm } from "@/components/event/EventForm";
import { LoadFailed, Missing } from "@/components/state/AppStates";
import { getEvent, getEventOptions, putEvent, type EntryEvent, type EventInput } from "@/lib/api";
import { EVENTS } from "@/lib/event";
import { toast } from "@/lib/toast";
import { useLoad } from "@/lib/useLoad";

const inputOf = ({ hostType, hostId, name, description, place, receiveStartsAt, receiveEndsAt, capacity, method, opensAt, closesAt, lateMinutes, leaveAllowed, departments }: EntryEvent): EventInput =>
  ({ hostType, hostId, name, description, place, receiveStartsAt, receiveEndsAt, capacity, method, opensAt, closesAt, lateMinutes, leaveAllowed, departments });

/** 행사 고치기. 그 행사를 올린 곳의 운영진만 연다 */
export default function EditEventPage({ params }: { params: Promise<{ id: string }> }) {
  const { id } = use(params), home = `${EVENTS}/${id}/manage`, goBack = useGoBack(home);
  const { value, error } = useLoad(useCallback(() => Promise.all([getEvent(id), getEventOptions()]), [id]));
  if (error) return <LoadFailed title="행사를 불러오지 못했어요" desc={error} />;
  if (!value) return null;
  const [event, options] = value, isPast = (time: string) => Date.parse(time) <= Date.parse(event.serverTime);
  if (!options.hosts.some((it) => it.id === event.hostId)) return <Missing title="이 행사를 맡은 운영진만 고칠 수 있어요" />;
  return (
    <EventForm title="행사 고치기" submit="저장하기" home={home} {...options} initial={inputOf(event)} opened={isPast(event.opensAt)} closed={isPast(event.closesAt)}
      onSubmit={async (body) => { await putEvent(id, body); toast("행사를 고쳤어요"); goBack(); }} />
  );
}
