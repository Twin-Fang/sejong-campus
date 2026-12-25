"use client";

import { useRouter } from "next/navigation";
import { useState } from "react";
import { BackLink } from "@/components/BackLink";
import { Button } from "@/components/Button";
import chat from "@/components/chat/chat.module.css";
import c from "@/components/community/community.module.css";
import { CourseSkeleton } from "@/components/course/CourseSkeleton";
import s from "@/components/course/course.module.css";
import { Dialog } from "@/components/Dialog";
import f from "@/components/friend/friend.module.css";
import { LoadFailed } from "@/components/state/AppStates";
import { changeNotificationSettings, disconnectEcampus, getNotificationSettings } from "@/lib/api";
import { attempt } from "@/lib/community";
import { COURSES } from "@/lib/ecampus";
import { toast } from "@/lib/toast";
import { useLoad } from "@/lib/useLoad";

const DOMAIN = "COURSE", DUE = ["COURSE_ASSIGNMENT", "COURSE_VIDEO"];

/** 내 과목 설정: 알림 켜고 끄기와 연결 끊기 */
export default function CourseSettingsPage() {
  const router = useRouter(), { value, error } = useLoad(getNotificationSettings), [changed, setChanged] = useState(value), [asking, setAsking] = useState(false), [busy, setBusy] = useState(false);
  const settings = changed ?? value, course = settings?.domains.find((it) => it.code === DOMAIN);
  if (error) return <LoadFailed title="설정을 불러오지 못했어요" desc={error} />;
  if (!settings || !course) return <CourseSkeleton />;
  // 묶음이 꺼져 있으면 하나를 켤 때 묶음도 켜고, 함께 켜지면 안 되는 나머지는 끈다
  async function toggle(code: string, on: boolean) {
    setBusy(true);
    const kinds = course!.enabled ? { [code]: on } : Object.fromEntries(course!.kinds.map((it) => [it.code, it.code === code]));
    await attempt(async () => setChanged(await changeNotificationSettings({ kinds, ...(!course!.enabled && { domains: { [DOMAIN]: true } }) })));
    setBusy(false);
  }
  async function disconnect() {
    setBusy(true);
    if (await attempt(disconnectEcampus)) { toast("연결을 끊고 가져온 것을 지웠어요", "undone"); router.replace(COURSES); }
    else { setAsking(false); setBusy(false); }
  }
  return (
    <div className={`${s.page} ${s.narrow}`}>
      <BackLink className={`${c.back} hit`} home={COURSES} />
      <h1>내 과목 설정</h1>
      <section style={{ marginTop: 28 }}>
        <h2>알림</h2>
        {settings.enabled ? null : <p className={s.about}>모든 알림이 꺼져 있어요. 앱의 알림 설정에서 켜면 아래에서 고른 것을 받아요.</p>}
        {course.kinds.map((it) => {
          const on = course.enabled && it.enabled;
          return <button key={it.code} type="button" className={f.setting} role="switch" aria-checked={on} disabled={busy} onClick={() => void toggle(it.code, !on)}><span>{it.label}{DUE.includes(it.code) ? <small>3일 전, 하루 전, 당일에 알려 드려요</small> : null}</span><i className={chat.switch} aria-hidden="true" /></button>;
        })}
      </section>
      <section style={{ marginTop: 28 }}>
        <h2>집현캠퍼스</h2>
        <Button onClick={() => setAsking(true)}>연결 끊기</Button>
      </section>
      <Dialog open={asking} onClose={() => setAsking(false)} title="연결을 끊을까요?" actions={<><Button onClick={() => setAsking(false)}>닫기</Button><Button variant="danger" disabled={busy} onClick={() => void disconnect()}>연결 끊기</Button></>}>
        가져온 공지 제목과 마감을 바로 지우고 과목 알림도 멈춰요. 과목 채팅방은 그대로 남아요.
      </Dialog>
    </div>
  );
}
