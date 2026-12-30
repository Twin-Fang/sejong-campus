import { useState } from "react";
import { Button } from "@/components/Button";
import { answerInterview, askInterviewChange, type RecruitForm } from "@/lib/api";
import { attempt } from "@/lib/community";
import { downloadInterview, interviewTime, isChangeWaiting } from "@/lib/interview";
import { useKept } from "@/lib/kept";
import { whenLabel } from "@/lib/when";
import s from "../../../clubs.module.css";
import r from "../../../recruit.module.css";
import { Slots } from "../../../Slots";
import { WriteDialog } from "../../../WriteDialog";

/** 지원자의 면접: 되는 시간을 고르고, 정해진 시간을 보고 바꿔 달라고 한다 */
export function MyInterview({ form: { clubId, postId, clubName, application }, onDone }: { form: RecruitForm; onDone: (message: string) => void }) {
  const { interview, schedule, documentPassed } = application!, [first] = useState(interview.available ?? []), [picked, setPicked] = useKept("slots", first), [editing, setEditing] = useState(false), [busy, setBusy] = useState(false), [writing, setWriting] = useState<"none" | "change" | null>(null);
  if (!schedule) return <section className={s.section} role="status"><h2>{documentPassed ? "서류에 합격했어요" : "곧 면접 시간을 정해요"}</h2><p className={s.note}>동아리가 면접 시간을 열면 알려 드려요.</p></section>;
  const until = whenLabel(schedule.answerUntil), close = () => setWriting(null);
  const facts = <dl className={s.facts}><div><dt>걸리는 시간</dt><dd>{schedule.minutes}분</dd></div><div><dt>장소</dt><dd>{/^https?:\/\/\S+$/.test(schedule.place) ? <a href={schedule.place} target="_blank" rel="noopener noreferrer">{schedule.place}</a> : schedule.place}</dd></div></dl>;
  async function save(slots: string[], note: string | null) {
    setBusy(true);
    if (await attempt(() => answerInterview(clubId, postId, slots, note))) onDone(slots.length ? "되는 시간을 보냈어요" : "동아리에 알렸어요");
    setBusy(false);
  }
  if (interview.sent) {
    return (
      <section className={s.section}>
        <h2>면접 시간이 정해졌어요</h2>
        <p className={r.when}>{interviewTime(interview.at!)}</p>
        {facts}
        {isChangeWaiting(interview) ? <p className={s.note} role="status">시간을 바꿔 달라고 보냈어요. 동아리가 확인하기 전까지는 지금 시간이 그대로예요.</p> : interview.changeKept ? <p className={s.note}>동아리가 시간을 바꾸기 어렵다고 했어요. 정해진 시간에 만나요.</p> : null}
        <div className={s.acts}><Button onClick={() => downloadInterview(clubName, interview.at!, schedule)}>내 일정에 넣기</Button>{isChangeWaiting(interview) ? null : <Button onClick={() => setWriting("change")}>시간 바꿔 달라고 하기</Button>}</div>
        {writing === "change" ? <WriteDialog title="시간을 바꿔 달라고 할까요?" desc="동아리가 확인하기 전까지는 지금 시간이 그대로예요." field="까닭과 되는 시간" placeholder="수업이 늦게 끝나요. 수요일은 다 괜찮아요" max={200} label="동아리에 보내기" onClose={close} onSend={async (text) => { if (await attempt(() => askInterviewChange(clubId, postId, text))) onDone("동아리에 보냈어요"); }} /> : null}
      </section>
    );
  }
  if (!schedule.answerOpen || (interview.available && !editing)) {
    const none = !interview.available?.length;
    return (
      <section className={s.section} role="status">
        <h2>{!interview.available ? "면접 시간을 정하고 있어요" : none ? "맞는 시간이 없다고 알렸어요" : `되는 시간 ${interview.available.length}개를 보냈어요`}</h2>
        <p className={s.note}>{interview.available ? "시간이 정해지면 알려 드려요." : "답을 받는 때가 지나서 동아리가 직접 정해요."}{schedule.answerOpen ? ` ${until}까지 고칠 수 있어요.` : ""}</p>
        {interview.available?.length ? <Slots slots={interview.available} /> : interview.note ? <p className={r.message}>{interview.note}</p> : null}
        {schedule.answerOpen ? <div className={s.acts}><Button onClick={() => setEditing(true)}>고른 시간 고치기</Button></div> : null}
      </section>
    );
  }
  return (
    <section className={s.section}>
      <h2>{documentPassed ? "서류에 합격했어요. " : ""}면접할 수 있는 시간을 모두 골라 주세요</h2>
      <p className={s.note}>많이 고를수록 시간을 맞추기 쉬워요. {until}까지 받아요.</p>
      {facts}
      <Slots slots={schedule.slots} isPicked={(slot) => picked.includes(slot)} onPick={(slot) => setPicked(picked.includes(slot) ? picked.filter((it) => it !== slot) : [...picked, slot])} />
      <div className={s.pair}><Button onClick={() => setWriting("none")}>맞는 시간이 없어요</Button><Button variant="danger" disabled={busy || !picked.length} onClick={() => void save(picked, null)}>{picked.length ? `되는 시간 ${picked.length}개 보내기` : "시간을 골라 주세요"}</Button></div>
      {writing === "none" ? <WriteDialog title="언제가 괜찮아요?" desc="동아리에 전할게요." field="되는 시간" placeholder="평일은 20시 이후에 갈 수 있어요" max={200} label="동아리에 알리기" onClose={close} onSend={(text) => save([], text)} /> : null}
    </section>
  );
}
