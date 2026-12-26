"use client";

import { useState } from "react";
import { Button } from "@/components/Button";
import type { EntryEvent } from "@/lib/api";
import { shortAt } from "@/lib/event";
import { toast } from "@/lib/toast";
import s from "./event.module.css";

const ALARM_BEFORE_MS = 10 * 60_000;

/** 아직 신청하지 않았고 마감하기 전이다 */
export const isApplying = ({ entry, canceled, closesAt }: EntryEvent, now: number) => !entry && !canceled && now < Date.parse(closesAt);

type Props = { event: EntryEvent; now: number; applying: boolean; problem: string; onApply: () => void; onAlarm: (on: boolean) => Promise<boolean> };

/** 신청 버튼. 여는 시각이 되면 스스로 열린다. 누를 수 없을 때도 초점을 받아 키보드로 기다릴 수 있다 */
export function ApplyDock({ event: { opensAt, methodLabel, resultAt, eligibility, alarm, leaveAllowed }, now, applying, problem, onApply, onAlarm }: Props) {
  const [saving, setSaving] = useState(false), opened = now >= Date.parse(opensAt), eligible = eligibility === "OK", ready = opened && eligible && !applying;
  const label = !eligible ? "신청 대상이 아니에요" : applying ? "신청하고 있어요" : !opened ? `${shortAt(opensAt, now)}에 열려요` : resultAt ? `${methodLabel} 신청하기` : "신청하기";
  async function changeAlarm() {
    setSaving(true);
    if (await onAlarm(!alarm)) toast(alarm ? "여는 알림을 껐어요" : "열리기 10분 전에 알려 드릴게요", alarm ? "undone" : "done");
    setSaving(false);
  }
  return (
    <>
      {eligible ? null : <p className={s.note}>{eligibility === "DEPARTMENT" ? "이 행사는 정해진 학과만 신청할 수 있어요." : `이 행사는 ${leaveAllowed ? "재학생과 휴학생" : "재학생"}만 신청할 수 있어요.`}</p>}
      {problem && !applying ? <p className={s.problem} role="alert">{problem}</p> : null}
      <Button variant="main" className={s.apply} aria-disabled={!ready} aria-busy={applying} onClick={() => { if (ready) onApply(); }}>{label}</Button>
      {eligible && Date.parse(opensAt) - now > ALARM_BEFORE_MS ? <Button className={s.btn} aria-pressed={alarm} disabled={saving} onClick={() => void changeAlarm()}>{alarm ? "여는 알림을 받고 있어요" : "여는 알림 받기"}</Button> : null}
    </>
  );
}
