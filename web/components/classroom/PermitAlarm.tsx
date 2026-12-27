"use client";

import { useState } from "react";
import { SwitchRow } from "@/components/course/SwitchRow";
import { getNotificationSettings } from "@/lib/api";
import { attempt } from "@/lib/community";
import { changeKind } from "@/lib/notificationSettings";
import { useLoad } from "@/lib/useLoad";

const DOMAIN = "ACADEMIC", KIND = "CLASSROOM_PERMIT";

/** 사용하는 날 아침의 알림을 켜고 끈다. 설정을 받지 못하면 보이지 않는다 */
export function PermitAlarm() {
  const { value } = useLoad(getNotificationSettings), [changed, setChanged] = useState(value), [busy, setBusy] = useState(false);
  const settings = changed ?? value, domain = settings?.domains.find((it) => it.code === DOMAIN), kind = domain?.kinds.find((it) => it.code === KIND);
  if (!settings || !domain || !kind) return null;
  async function toggle(on: boolean) {
    setBusy(true);
    await attempt(async () => setChanged(await changeKind(settings!, DOMAIN, KIND, on)));
    setBusy(false);
  }
  return <SwitchRow label="사용하는 날 아침에 알림 받기" about={settings.enabled ? "세종캠퍼스에서 한 강의실 예약만 알려 드려요" : "모든 알림이 꺼져 있어요. 앱의 알림 설정에서 켜면 받을 수 있어요."} on={settings.enabled && domain.enabled && kind.enabled} disabled={busy || !settings.enabled} onChange={(on) => void toggle(on)} />;
}
