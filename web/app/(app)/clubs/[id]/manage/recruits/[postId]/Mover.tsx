import { clubApi, type RecruitApplication, type RecruitApplications } from "@/lib/api";
import { toast } from "@/lib/toast";
import r from "../../../../recruit.module.css";
import { Slots } from "../../../../Slots";

const same = (one: string, other: string | null) => other !== null && Date.parse(one) === Date.parse(other);
export const seatedAt = (people: RecruitApplication[], slot: string) => people.filter((it) => !it.withdrawn && same(slot, it.interview.at));

/** 한 명의 면접 시간을 고르는 칸. 이미 알린 학생이면 고르자마자 다시 알린다 */
export function Mover({ clubId, found: { postId, applications, interview }, application, busy, run, onDone }: { clubId: string; found: RecruitApplications; application: RecruitApplication; busy: boolean; run: (action: () => Promise<unknown>) => Promise<boolean>; onDone: () => void }) {
  const { at, available, sent } = application.interview, others = applications.filter((it) => it.id !== application.id), isFull = (slot: string) => busy || seatedAt(others, slot).length >= interview!.capacity;
  const move = (slot: string) => void run(() => clubApi.moveInterview(clubId, postId, application.id, slot)).then((ok) => { if (ok) { onDone(); if (sent) toast("옮기고 학생에게 알렸어요"); } });
  return <div className={r.mover}><Slots slots={interview!.slots} isPicked={(slot) => same(slot, at)} isFull={isFull} noteOf={(slot) => (isFull(slot) ? "찼어요" : available?.includes(slot) ? "고른 시간" : "\u00a0")} onPick={move} /></div>;
}
