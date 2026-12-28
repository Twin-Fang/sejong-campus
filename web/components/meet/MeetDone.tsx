"use client";

import { useState } from "react";
import { Button } from "@/components/Button";
import { Dialog } from "@/components/Dialog";
import { Face } from "@/components/Face";
import { reopenMeet, type Meet, type MeetParticipant, type MeetTime } from "@/lib/api";
import { attempt } from "@/lib/community";
import { dayText, slotsIn } from "@/lib/meet";
import { copyInvite } from "./copyInvite";
import s from "./meet.module.css";

const People = ({ people }: { people: MeetParticipant[] }) => <ul className={s.people}>{people.map((it) => <li key={it.memberId}><Face code={it.avatar} photo={it.photoUrl} size={48} />{it.me ? "나" : it.name}</li>)}</ul>;

/** 시간을 정한 뒤의 방. 만든 사람은 다시 정할 수 있다 */
export function MeetDone({ meet, time, onReopen }: { meet: Meet; time: MeetTime; onReopen: () => Promise<void> }) {
  const [asking, setAsking] = useState(false), [busy, setBusy] = useState(false), slots = slotsIn(time);
  const able = meet.participants.filter((it) => slots.every((slot) => it.slots.includes(slot))), others = meet.participants.filter((it) => !able.includes(it));
  async function reopen() {
    setBusy(true);
    if (await attempt(() => reopenMeet(meet.id))) await onReopen();
    setBusy(false);
    setAsking(false);
  }
  return (
    <div className={s.done}>
      <p>약속 시간을 정했어요</p>
      <p className={s.when}>{dayText(time.date).replace(/ \((.)\)$/, " $1요일")} <span>{time.startTime} ~ {time.endTime}</span></p>
      <p className={s.note}>참여한 사람의 할 일에도 넣었어요.</p>
      {able.length ? <><h2>{others.length ? `이 시간이 되는 사람 ${able.length}명` : `${able.length}명이 만나요`}</h2><People people={able} /></> : null}
      {others.length ? <><h2>시간을 확인해 주세요</h2><p className={s.note}>이 시간을 고르지 않은 사람이에요.</p><People people={others} /></> : null}
      <div className={s.finish}>
        {meet.creator ? <Button onClick={() => setAsking(true)}>시간 다시 정하기</Button> : null}
        <Button onClick={() => copyInvite(meet)}>링크 복사하기</Button>
      </div>
      <Dialog open={asking} onClose={() => setAsking(false)} title="시간을 다시 정할까요?" actions={<><Button onClick={() => setAsking(false)}>닫기</Button><Button variant="danger" disabled={busy} onClick={() => void reopen()}>다시 정하기</Button></>}>
        정한 시간이 풀리고, 참여한 사람이 되는 시간을 다시 고칠 수 있어요.
      </Dialog>
    </div>
  );
}
