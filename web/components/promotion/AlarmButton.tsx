"use client";

import { useState } from "react";
import { Button } from "@/components/Button";
import { setPromotionAlarm, type Promotion } from "@/lib/api";
import { toast } from "@/lib/toast";

const ALARM_BEFORE_MS = 10 * 60_000;

type Props = { promotion: Promotion; now: number; change: (action: () => Promise<unknown>) => Promise<boolean>; main?: boolean };

/** 여는 알림. 열리기 10분 전부터는 기다리면 되므로 보이지 않는다 */
export function AlarmButton({ promotion: { id, startsAt, alarm }, now, change, main }: Props) {
  const [saving, setSaving] = useState(false);
  if (Date.parse(startsAt) - now <= ALARM_BEFORE_MS) return null;
  async function toggle() {
    setSaving(true);
    if (await change(() => setPromotionAlarm(id, !alarm))) toast(alarm ? "여는 알림을 껐어요" : "열리기 10분 전에 알려 드릴게요", alarm ? "undone" : "done");
    setSaving(false);
  }
  return <Button variant={main && !alarm ? "main" : "neutral"} aria-pressed={alarm} disabled={saving} onClick={() => void toggle()}>{alarm ? "여는 알림을 받고 있어요" : "여는 알림 받기"}</Button>;
}
