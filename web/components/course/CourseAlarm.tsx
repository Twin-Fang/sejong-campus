"use client";

import Link from "next/link";
import { useState } from "react";
import { Sheet } from "@/components/community/Sheet";
import { Icon } from "@/components/Icon";
import ui from "@/components/ui.module.css";
import { changeCourseNotifications, getNotificationSettings, type EcampusCourse, type NotificationSettings } from "@/lib/api";
import { attempt } from "@/lib/community";
import { alarmKinds, COURSES } from "@/lib/ecampus";
import { SwitchRow } from "./SwitchRow";
import s from "./course.module.css";

/** 과목 하나의 알림을 고르는 창. 모든 과목에서 끈 알림은 여기에서 켤 수 없어 어디에서 켜는지 알린다 */
export function CourseAlarmSheet({ course, settings, linked = false, onChange, onClose }: { course: EcampusCourse; settings: NotificationSettings; /** 내 과목 설정으로 가는 단추를 둔다 */ linked?: boolean; onChange: (mutedKinds: string[]) => void; onClose: () => void }) {
  const [busy, setBusy] = useState(false), kinds = alarmKinds(settings, course.mutedKinds), blocked = kinds.some((it) => !it.enabled);
  async function change(codes: string[], on: boolean) {
    if (busy) return;
    setBusy(true);
    await attempt(async () => onChange((await changeCourseNotifications(course.id, Object.fromEntries(codes.map((code) => [code, on])))).mutedKinds));
    setBusy(false);
  }
  return (
    <Sheet title="과목 알림" desc={course.name} onClose={onClose}
      action={linked && blocked ? <Link href={`${COURSES}/settings`} className={`${ui.btn} ${s.open}`}>설정에서 켜기</Link> : undefined}
      form={
        <div className={s.alarms}>
          {settings.enabled ? null : <p>모든 알림이 꺼져 있어요. 앱의 알림 설정에서 켜면 아래에서 고른 것을 받아요.</p>}
          {blocked ? <p>모든 과목에서 끈 알림은 내 과목 설정의 알림에서 켤 수 있어요.</p> : null}
          <SwitchRow label="이 과목 알림 받기" on={kinds.some((it) => it.on)} disabled={kinds.every((it) => !it.enabled)} onChange={(on) => void change(kinds.map((it) => it.code), on)} />
          {kinds.map((it) => <SwitchRow key={it.code} label={it.label} about={it.enabled ? undefined : "모든 과목에서 꺼 뒀어요"} on={it.on} disabled={!it.enabled} onChange={(on) => void change([it.code], on)} />)}
        </div>
      } />
  );
}

/** 과목 화면에서 그 과목의 알림을 바로 고른다 */
export function CourseAlarm({ course }: { course: EcampusCourse }) {
  const [settings, setSettings] = useState<NotificationSettings | null>(null), [mutedKinds, setMutedKinds] = useState(course.mutedKinds);
  return (
    <>
      <button type="button" aria-haspopup="dialog" onClick={() => void attempt(async () => setSettings(await getNotificationSettings()))}><Icon name="bell" size={20} />과목 알림</button>
      {settings ? <CourseAlarmSheet course={{ ...course, mutedKinds }} settings={settings} linked onChange={setMutedKinds} onClose={() => setSettings(null)} /> : null}
    </>
  );
}
