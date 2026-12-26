"use client";

import Link from "next/link";
import { useRouter } from "next/navigation";
import { use, useCallback, useState, type CSSProperties } from "react";
import { BackLink } from "@/components/BackLink";
import { Button } from "@/components/Button";
import c from "@/components/community/community.module.css";
import m from "@/components/market/market.module.css";
import ui from "@/components/ui.module.css";
import { answerClubPoll, clubApi, type ClubPoll } from "@/lib/api";
import { pollEnd } from "@/lib/club";
import { attempt } from "@/lib/community";
import { toast } from "@/lib/toast";
import s from "../../../clubs.module.css";
import { ClubFailed } from "../../../ClubFailed";
import { ClubRowsSkeleton } from "../../../ClubSkeleton";
import { People, Remind } from "../../../People";
import { useConfirm } from "../../../useConfirm";
import { useMemberPage } from "../../../useMemberPage";

type Send = (optionIds: string[], done: string) => Promise<boolean>;

/** 보기를 고른다. 다시 고를 때는 전에 고른 것에서 시작한다 */
function Vote({ poll, busy, send, onClose }: { poll: ClubPoll; busy: boolean; send: Send; onClose?: () => void }) {
  const [picked, setPicked] = useState(() => poll.options.filter((it) => it.mine).map((it) => it.id));
  return (
    <form className={s.section} onSubmit={(e) => { e.preventDefault(); void send(picked, "투표했어요").then((ok) => { if (ok) onClose?.(); }); }}>
      <fieldset className={s.options} style={{ marginTop: 0 }}>
        <legend>{poll.multiple ? "여러 개 고를 수 있어요" : "하나를 골라 주세요"}</legend>
        {poll.options.map(({ id, content }) => <label key={id} className={s.option}><input type={poll.multiple ? "checkbox" : "radio"} name="option" checked={picked.includes(id)} onChange={(e) => setPicked(!poll.multiple ? [id] : e.target.checked ? [...picked, id] : picked.filter((it) => it !== id))} /><span>{content}</span></label>)}
      </fieldset>
      <div className={c.dock} style={{ marginTop: 16 }}><Button type="submit" variant="main" disabled={busy || !picked.length}>투표하기</Button>{onClose ? <Button variant="link" onClick={onClose}>바꾸지 않고 닫기</Button> : null}</div>
    </form>
  );
}

/** 보기마다 고른 수와 막대. 내가 고른 것은 대표색이다 */
const Result = ({ poll }: { poll: ClubPoll }) => (
  <section className={s.section}>
    <h2>{poll.closed ? "결과" : "지금까지 결과"}</h2>
    <ul className={s.bars}>
      {poll.options.map((it) => (
        <li key={it.id} data-mine={it.mine ? "" : undefined}>
          <p><span>{it.content}{it.mine ? " · 내가 골랐어요" : ""}</span><b>{it.count}명</b></p>
          <i style={{ "--part": poll.answered ? it.count! / poll.answered : 0 } as CSSProperties} />
          {it.voters ? <People title="고른 사람" people={it.voters} /> : null}
        </li>
      ))}
    </ul>
  </section>
);

export default function PollPage({ params }: { params: Promise<{ id: string; pollId: string }> }) {
  const { id, pollId } = use(params), router = useRouter(), { ask, dialog } = useConfirm(), [again, setAgain] = useState(false), base = `/clubs/${id}/polls`;
  const { found, failure, busy, run } = useMemberPage(id, useCallback((club: string) => clubApi.getPoll(club, pollId), [pollId]));
  if (failure) return <ClubFailed failure={failure} what="투표를" />;
  if (!found) return <ClubRowsSkeleton />;
  const { data: poll, managed } = found, answered = poll.options.some((it) => it.mine), waiting = poll.total - poll.answered;
  const send: Send = async (optionIds, done) => { const ok = await run(() => answerClubPoll(id, pollId, optionIds)); if (ok) toast(done); return ok; };
  const remind = () => run(async () => { const { reminded } = await clubApi.remind(id, "polls", pollId); toast(`${reminded}명에게 다시 알렸어요`); });
  const close = () => ask({ title: "투표를 마감할까요?", desc: "더 고르거나 바꿀 수 없고 부원 모두 결과를 볼 수 있어요.", label: "마감하기", run: async () => { if (await run(() => clubApi.closePoll(id, pollId))) toast("투표를 마감했어요"); } });
  const drop = () => ask({ title: "이 투표를 지울까요?", desc: "고른 답도 함께 지우고 되돌릴 수 없어요.", label: "지우기", run: () => attempt(async () => { await clubApi.deletePoll(id, pollId); toast("투표를 지웠어요"); router.replace(base); }) });
  return (
    <div className={s.page}>
      <BackLink className={`${c.back} hit`} home={base} />
      <h1>{poll.question}</h1>
      <p className={s.note}>{pollEnd(poll)} · {poll.total}명 중 {poll.answered}명이 답했어요</p>
      {poll.anonymous ? <p className={m.tip}>익명 투표예요. 누가 골랐는지는 운영진도 볼 수 없어요.</p> : null}
      {!poll.closed && (again || !answered) ? <Vote poll={poll} busy={busy} send={send} onClose={again ? () => setAgain(false) : undefined} /> : null}
      {poll.resultVisible ? <Result poll={poll} /> : <p className={s.note}>답하면 지금까지의 결과를 볼 수 있어요.</p>}
      {answered && !poll.closed && !again ? <div className={s.acts}><Button onClick={() => setAgain(true)}>다시 고르기</Button><Button disabled={busy} onClick={() => void send([], "고른 것을 취소했어요")}>고른 것 취소하기</Button></div> : null}
      {managed ? (
        <section className={s.section}>
          <h2>투표 관리</h2>
          {poll.people ? <People title="답하지 않은 사람" people={poll.people.unanswered} /> : null}
          <div className={s.acts}>
            {poll.closed ? null : <><Remind waiting={waiting} remindedOn={poll.remindedOn} busy={busy} onRemind={() => void remind()} /><Link href={`${base}/${pollId}/edit`} className={ui.btn}>고치기</Link><Button onClick={close}>지금 마감하기</Button></>}
            <Button onClick={drop}>지우기</Button>
          </div>
        </section>
      ) : null}
      {dialog}
    </div>
  );
}
