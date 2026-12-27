"use client";

import { Icon } from "@/components/Icon";
import { getFriends, type FeedAudience } from "@/lib/api";
import { useLoad } from "@/lib/useLoad";
import s from "./feed.module.css";

/** 누구에게 보여 줄지 고르기 */
export function AudiencePicker({ value, onChange }: { value: FeedAudience; onChange: (value: FeedAudience) => void }) {
  const { value: friends } = useLoad(getFriends);
  const choices = [
    { value: "ALL" as const, icon: "person" as const, label: "모두", about: "세종대 학생이면 볼 수 있어요" },
    { value: "FRIENDS" as const, icon: "people" as const, label: "친구에게만", about: friends?.length ? `친구 ${friends.length}명만 볼 수 있어요` : "나와 친구만 볼 수 있어요" },
  ];
  return (
    <div className={s.audience} role="group" aria-label="누구에게 보여 줄까요?">
      <b aria-hidden="true">누구에게 보여 줄까요?</b>
      {choices.map((it) => <button key={it.value} type="button" aria-pressed={it.value === value} onClick={() => onChange(it.value)}><Icon name={it.icon} /><span>{it.label}<small>{it.about}</small></span>{it.value === value ? <Icon name="check" /> : null}</button>)}
    </div>
  );
}
