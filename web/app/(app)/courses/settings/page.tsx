"use client";

import { useRouter } from "next/navigation";
import { useState } from "react";
import { BackLink } from "@/components/BackLink";
import { Button } from "@/components/Button";
import c from "@/components/community/community.module.css";
import { CourseAlarmSheet } from "@/components/course/CourseAlarm";
import { CourseFailed } from "@/components/course/CourseFailed";
import { CourseSkeleton } from "@/components/course/CourseSkeleton";
import { SwitchRow } from "@/components/course/SwitchRow";
import s from "@/components/course/course.module.css";
import { Dialog } from "@/components/Dialog";
import { Icon } from "@/components/Icon";
import { changeCourseInfo, changeNotificationSettings, disconnectEcampus, getEcampusCourses, getNotificationSettings, type CourseInfo } from "@/lib/api";
import { attempt } from "@/lib/community";
import { alarmSummary, COURSE_INFO, COURSES } from "@/lib/ecampus";
import { toast } from "@/lib/toast";
import { useLoad } from "@/lib/useLoad";

const DOMAIN = "COURSE", DUE = ["COURSE_ASSIGNMENT", "COURSE_VIDEO"];

const load = async () => {
  const [settings, { courses, hiddenInfo }] = await Promise.all([getNotificationSettings(), getEcampusCourses()]);
  return { settings, courses, hiddenInfo };
};

/** 내 과목 설정: 과목에 보일 정보, 모든 과목과 과목마다의 알림, 연결 끊기 */
export default function CourseSettingsPage() {
  const router = useRouter(), { value, failure } = useLoad(load), [changed, setChanged] = useState(value), [picked, setPicked] = useState<number | null>(null), [asking, setAsking] = useState(false), [busy, setBusy] = useState(false);
  const now = changed ?? value, course = now?.settings.domains.find((it) => it.code === DOMAIN);
  if (failure) return <CourseFailed error={failure} title="설정을 찾지 못했어요" />;
  if (!now || !course) return <CourseSkeleton />;
  const { settings, courses, hiddenInfo } = now, chosen = courses.find((it) => it.id === picked);
  async function run(action: () => Promise<Partial<typeof now>>) {
    if (busy) return;
    setBusy(true);
    await attempt(async () => { const next = await action(); setChanged({ ...now!, ...next }); });
    setBusy(false);
  }
  // 묶음이 꺼져 있으면 하나를 켤 때 묶음도 켜고, 함께 켜지면 안 되는 나머지는 끈다
  const toggle = (code: string, on: boolean) => run(async () => {
    const kinds = course!.enabled ? { [code]: on } : Object.fromEntries(course!.kinds.map((it) => [it.code, it.code === code]));
    return { settings: await changeNotificationSettings({ kinds, ...(!course!.enabled && { domains: { [DOMAIN]: true } }) }) };
  });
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
        <h2>과목에 보일 정보</h2>
        {(Object.keys(COURSE_INFO) as CourseInfo[]).map((it) => <SwitchRow key={it} label={COURSE_INFO[it]} on={!hiddenInfo.includes(it)} onChange={(on) => void run(() => changeCourseInfo({ [it]: on }))} />)}
      </section>
      <section style={{ marginTop: 28 }}>
        <h2>알림</h2>
        <p className={s.about}>{settings.enabled ? "모든 과목에 적용해요." : "모든 알림이 꺼져 있어요. 앱의 알림 설정에서 켜면 아래에서 고른 것을 받아요."}</p>
        {course.kinds.map((it) => <SwitchRow key={it.code} label={it.label} about={DUE.includes(it.code) ? "3일 전, 하루 전, 당일에 알려 드려요" : undefined} on={course.enabled && it.enabled} onChange={(on) => void toggle(it.code, on)} />)}
      </section>
      {courses.length ? (
        <section style={{ marginTop: 28 }}>
          <h2>과목별 알림</h2>
          <ul className={s.rows}>
            {courses.map((it) => <li key={it.id}><button type="button" aria-haspopup="dialog" onClick={() => setPicked(it.id)}><span><strong>{it.name}</strong><small>{alarmSummary(settings, it.mutedKinds)}</small></span><Icon name="next" size={20} /></button></li>)}
          </ul>
        </section>
      ) : null}
      <section style={{ marginTop: 28 }}>
        <h2>집현캠퍼스</h2>
        <Button onClick={() => setAsking(true)}>연결 끊기</Button>
      </section>
      {chosen ? <CourseAlarmSheet course={chosen} settings={settings} onChange={(mutedKinds) => setChanged({ ...now, courses: courses.map((it) => (it.id === picked ? { ...it, mutedKinds } : it)) })} onClose={() => setPicked(null)} /> : null}
      <Dialog open={asking} onClose={() => setAsking(false)} title="연결을 끊을까요?" actions={<><Button onClick={() => setAsking(false)}>닫기</Button><Button variant="danger" disabled={busy} onClick={() => void disconnect()}>연결 끊기</Button></>}>
        가져온 공지 제목과 마감, 과목 설정을 바로 지우고 과목 알림도 멈춰요. 과목 채팅방은 그대로 남아요.
      </Dialog>
    </div>
  );
}
