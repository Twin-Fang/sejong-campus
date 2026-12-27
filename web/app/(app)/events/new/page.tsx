"use client";

import { useRouter } from "next/navigation";
import { EventForm } from "@/components/event/EventForm";
import { LoadFailed, Missing } from "@/components/state/AppStates";
import { createEvent, getEventOptions } from "@/lib/api";
import { EVENTS } from "@/lib/event";
import { toast } from "@/lib/toast";
import { useLoad } from "@/lib/useLoad";

/** 행사 올리기. 동아리 운영진이나 단체를 맡은 학생만 쓴다 */
export default function NewEventPage() {
  const router = useRouter(), { value, error } = useLoad(getEventOptions);
  if (error) return <LoadFailed title="행사를 올릴 준비를 하지 못했어요" desc={error} />;
  if (!value) return null;
  if (!value.hosts.length) return <Missing title="맡은 동아리나 단체가 있으면 행사를 올릴 수 있어요" />;
  return (
    <EventForm title="행사 올리기" submit="행사 올리기" home={EVENTS} {...value}
      onSubmit={async (body) => { const { id } = await createEvent(body); toast("행사를 올렸어요"); router.replace(`${EVENTS}/${id}/manage`); }} />
  );
}
