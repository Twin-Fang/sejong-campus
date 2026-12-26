"use client";

import Link from "next/link";
import { useRouter } from "next/navigation";
import { use, useCallback, useState } from "react";
import { BackLink } from "@/components/BackLink";
import { Button } from "@/components/Button";
import c from "@/components/community/community.module.css";
import ui from "@/components/ui.module.css";
import { answerClubEvent, clubApi, type ClubAttendee, type ClubEvent } from "@/lib/api";
import { EVENT_STATUS_LABELS, eventTime } from "@/lib/club";
import { won } from "@/lib/eventForm";
import { attempt } from "@/lib/community";
import { toast } from "@/lib/toast";
import { whenLabel } from "@/lib/when";
import s from "../../../clubs.module.css";
import { ClubFailed } from "../../../ClubFailed";
import { ClubRowsSkeleton } from "../../../ClubSkeleton";
import { MyAnswers, MyPayment, type Act } from "../../../MyApplication";
import { InviteClubs } from "../../../InviteClubs";
import { People, Remind } from "../../../People";
import { useConfirm } from "../../../useConfirm";
import { useMemberPage } from "../../../useMemberPage";

/** 참석과 불참. 답을 받는 동안에는 언제든 바꿀 수 있다 */
function Answer({ clubId, event: { id, myAttending, answerOpen, answerUntil }, busy, act }: { clubId: string; event: ClubEvent; busy: boolean; act: Act }) {
  const pick = (attending: boolean) => void act(() => answerClubEvent(clubId, id, attending), attending ? "참석한다고 알렸어요" : "참석하지 않는다고 알렸어요");
  if (!answerOpen) return <section className={s.section}><h2>{myAttending === null ? "답을 받는 시간이 끝났어요" : myAttending ? "참석한다고 답했어요" : "참석하지 않는다고 답했어요"}</h2></section>;
  return (
    <section className={s.section}>
      <h2>{myAttending === null ? "참석해요?" : myAttending ? "참석한다고 답했어요" : "참석하지 않는다고 답했어요"}</h2>
      <p className={s.note}>{answerUntil ? `${whenLabel(answerUntil)}까지` : "행사를 시작하기 전까지"} 바꿀 수 있어요.</p>
      <div className={s.pair}>
        <Button variant={myAttending === true ? "danger" : "neutral"} aria-pressed={myAttending === true} disabled={busy} onClick={() => pick(true)}>참석할게요</Button>
        <Button variant={myAttending === false ? "danger" : "neutral"} aria-pressed={myAttending === false} disabled={busy} onClick={() => pick(false)}>참석하지 않아요</Button>
      </div>
    </section>
  );
}

/** 신청서로 참석을 받는 행사의 답. 신청하기 전에 보인다 */
function FormAnswer({ clubId, event: { id, myAttending, answerOpen, answerUntil, startsAt, form, myApplication }, busy, act }: { clubId: string; event: ClubEvent; busy: boolean; act: Act }) {
  const absent = myAttending === false;
  if (!answerOpen) return <section className={s.section}><h2>{absent ? "참석하지 않는다고 답했어요" : "신청을 받는 시간이 끝났어요"}</h2></section>;
  return (
    <section className={s.section}>
      <h2>{absent ? "참석하지 않는다고 답했어요" : "참석해요?"}</h2>
      <p className={s.note}>{myApplication ? "운영진이 신청을 취소했어요. 참가비를 낸 기록은 남아 있어서 다시 신청하면 이어져요." : `${whenLabel(answerUntil ?? startsAt)}까지 ${absent ? "바꿀" : "신청할"} 수 있어요.${form!.fee ? ` 참가비는 ${won(form!.fee.amount)}이에요.` : ""}`}</p>
      <div className={s.pair}>
        {myApplication ? null : <Button variant={absent ? "danger" : "neutral"} aria-pressed={absent} disabled={busy} onClick={() => void act(() => answerClubEvent(clubId, id, false), "참석하지 않는다고 알렸어요")}>참석하지 않아요</Button>}
        <Link href={`/clubs/${clubId}/events/${id}/apply`} className={`${ui.btn} ${absent ? "" : ui.danger}`}>신청서 쓰기</Link>
      </div>
    </section>
  );
}

/** 함께하는 동아리. 여는 동아리의 운영진은 초대하고 뺄 수 있다 */
function Clubs({ event, hosting, onRemove, onInvite }: { event: ClubEvent; hosting: boolean; onRemove: (club: ClubEvent["clubs"][number]) => void; onInvite: () => void }) {
  if (event.clubs.length < 2 && !hosting) return null;
  return (
    <section className={s.section}>
      <h2>함께하는 동아리</h2>
      {event.clubs.length > 1 ? (
        <ul className={s.rows}>
          {event.clubs.map((it) => (
            <li key={it.clubId}>
              <Link href={`/clubs/${it.clubId}`} className={s.club}><span><strong>{it.name}</strong><small>{[EVENT_STATUS_LABELS[it.status], it.attending === null ? "" : `${it.attending}명 참석`].filter(Boolean).join(" · ")}</small></span></Link>
              {hosting && (it.status === "PENDING" || it.status === "ACCEPTED") ? <Button aria-label={`${it.name} 빼기`} onClick={() => onRemove(it)}>빼기</Button> : null}
            </li>
          ))}
        </ul>
      ) : <p className={s.note}>다른 동아리를 초대하면 함께 여는 행사가 돼요. 초대를 받아들인 동아리의 부원도 보고 답할 수 있어요.</p>}
      {hosting && !event.canceled ? <div className={s.acts}><Button onClick={onInvite}>동아리 초대하기</Button></div> : null}
    </section>
  );
}

export default function EventPage({ params }: { params: Promise<{ id: string; eventId: string }> }) {
  const { id, eventId } = use(params), router = useRouter(), { ask, dialog } = useConfirm(), [inviting, setInviting] = useState(false), base = `/clubs/${id}/events`;
  const { found, failure, busy, run } = useMemberPage(id, useCallback((club: string) => clubApi.getEvent(club, eventId), [eventId]));
  const [now] = useState(() => Date.now());
  if (failure) return <ClubFailed failure={failure} what="행사를" />;
  if (!found) return <ClubRowsSkeleton />;
  const { data: event, managed } = found, { counts, people, status, clubs: [host] } = event;
  const over = Date.parse(event.endsAt ?? event.startsAt) <= now, hosting = managed && status === "HOST", together = event.clubs.filter((it) => it.status === "HOST" || it.status === "ACCEPTED").length > 1;
  const act: Act = async (action, done) => { if (await run(action)) toast(done); };
  const leave = (action: () => Promise<unknown>, done: string) => attempt(async () => { await action(); toast(done); router.replace(base); });
  const names = (list: ClubAttendee[]) => list.map((it) => ({ ...it.person, about: together ? it.clubName : undefined }));
  // 신청서와 참가비 기록은 회계에 쓰므로 동아리가 빠져도 남는다
  const lost = event.form ? "볼 수 없어요. 이미 낸 신청서와 참가비 기록은 여는 동아리에 남아요." : "볼 수 없고 참석 답도 지워요.", { form, review, myApplication: mine } = event, applied = !!mine?.submittedAt;
  const removeClub = ({ clubId, name }: ClubEvent["clubs"][number]) => ask({ title: `${name} 초대를 취소할까요?`, desc: `그 동아리의 부원은 이 행사를 ${lost}`, label: "빼기", run: () => act(() => clubApi.removeEventClub(id, eventId, clubId), "행사에서 뺐어요") });
  const cancel = () => ask({ title: "행사를 취소할까요?", desc: `함께하는 모든 동아리의 부원에게 취소했다고 알려요. 되돌릴 수 없어요.${review?.locked ? " 신청서와 참가비 기록은 남아요." : ""}`, label: "행사 취소하기", run: () => act(() => clubApi.cancelEvent(id, eventId), "행사를 취소했어요") });
  const drop = () => {
    const remove = { desc: "지우면 되돌릴 수 없어요.", label: "지우기", run: () => leave(() => clubApi.deleteEvent(id, eventId), "행사를 지웠어요") };
    ask(review?.locked ? { title: "신청서도 함께 지울까요?", desc: `신청서 ${review.applied}개${form?.fee ? "와 송금 캡처, 참가비 기록" : ""}도 함께 지워요. 필요하면 먼저 엑셀로 받아 두세요.`, label: "모두 지우기", next: { ...remove, title: "정말 지울까요?" } } : { ...remove, title: "이 행사를 지울까요?" });
  };
  const quit = () => ask({ title: "함께하지 않을까요?", desc: `우리 동아리 부원은 이 행사를 ${lost}`, label: "함께하지 않기", run: () => leave(() => clubApi.answerInvitation(id, eventId, false), "함께하지 않는다고 알렸어요") });
  const remind = () => run(async () => { const { reminded } = await clubApi.remind(id, "events", eventId); toast(`${reminded}명에게 다시 알렸어요`); });
  const facts: [string, string | null][] = [["언제", eventTime(event)], ["어디서", event.place], ["여는 곳", status === "HOST" ? null : host.name], ["답하는 기한", event.answerable && event.answerUntil ? `${whenLabel(event.answerUntil)}까지` : null], ["참가비", form?.fee ? won(form.fee.amount) : null]];
  return (
    <div className={s.page}>
      <BackLink className={`${c.back} hit`} home={base} />
      <h1>{event.name}</h1>
      {event.canceled ? <p className={`${s.when} ${s.hot}`} role="status">취소한 행사예요</p> : null}
      {mine && applied ? <MyPayment clubId={id} event={event} mine={mine} busy={busy} act={act} /> : null}
      <dl className={s.facts}>{facts.map(([name, value]) => value ? <div key={name}><dt>{name}</dt><dd>{value}</dd></div> : null)}</dl>
      {event.description ? <p className={s.text}>{event.description}</p> : null}
      {managed && status === "PENDING" && !event.canceled && !over ? (
        <section className={s.section}>
          <h2>{host.name}에서 함께 열자고 했어요</h2>
          <p className={s.note}>함께하면 우리 부원에게도 알리고 참석 답을 받아요.</p>
          <div className={s.pair}><Button disabled={busy} onClick={quit}>함께하지 않기</Button><Button variant="danger" disabled={busy} onClick={() => void act(() => clubApi.answerInvitation(id, eventId, true), "함께한다고 알렸어요")}>함께하기</Button></div>
        </section>
      ) : null}
      {event.answerable && !event.canceled && (status === "HOST" || status === "ACCEPTED") && !applied ? form ? <FormAnswer clubId={id} event={event} busy={busy} act={act} /> : <Answer clubId={id} event={event} busy={busy} act={act} /> : null}
      {mine && applied ? <MyAnswers clubId={id} event={event} mine={mine} busy={busy} act={act} ask={ask} /> : null}
      {counts ? (
        <section className={s.section}>
          <h2>{counts.attending}명이 {form ? "신청했어요" : "참석해요"}</h2>
          <p className={s.note}>참석하지 않는 사람 {counts.absent}명 · 답하지 않은 사람 {counts.total - counts.attending - counts.absent}명</p>
          {review?.waiting ? <p className={s.note}>참가비 확인 전 <b className={s.hot}>{review.waiting}명</b></p> : null}
          {review?.locked ? <div className={s.acts}><Link href={`${base}/${eventId}/applications`} className={`${ui.btn} ${ui.danger}`}>신청한 사람 보기</Link></div> : null}
          {people ? (
            <>
              <People title={form ? "신청한 사람" : "참석하는 사람"} people={names(people.attending)} /><People title="참석하지 않는 사람" people={names(people.absent)} /><People title="답하지 않은 사람" people={names(people.unanswered)} />
              {event.answerOpen ? <div className={s.acts}><Remind waiting={people.unanswered.length} remindedOn={event.remindedOn} busy={busy} onRemind={() => void remind()} /></div> : null}
            </>
          ) : null}
        </section>
      ) : null}
      <Clubs event={event} hosting={hosting && !over} onRemove={removeClub} onInvite={() => setInviting(true)} />
      {hosting && !event.canceled && !over ? (
        <section className={s.section}>
          <h2>다른 학생에게도 알릴까요?</h2>
          <p className={s.note}>이름, 때, 장소만 옮겨 적어요. 부원에게 쓴 내용은 옮기지 않아요.</p>
          <div className={s.acts}><Link href={`/student-news/new?club=${id}&event=${eventId}`} className={`${ui.btn} ${ui.danger}`}>학생 소식으로 알리기</Link></div>
        </section>
      ) : null}
      {hosting ? <div className={s.acts}>{event.canceled || over ? null : <><Link href={`${base}/${eventId}/edit`} className={ui.btn}>고치기</Link><Button onClick={cancel}>행사 취소하기</Button></>}{event.canceled || over ? <Button onClick={drop}>지우기</Button> : null}</div> : null}
      {managed && status === "ACCEPTED" && !over && !event.canceled ? <div className={s.acts}><Button onClick={quit}>함께하지 않기</Button></div> : null}
      {inviting ? <InviteClubs hostId={id} invited={event.clubs.filter((it) => it.status !== "DECLINED").map((it) => it.clubId)} busy={busy} onClose={() => setInviting(false)} onInvite={async (clubIds) => { if (await run(() => clubApi.inviteClubs(id, eventId, clubIds))) { setInviting(false); toast("초대했어요. 운영진에게 알렸어요."); } }} /> : null}
      {dialog}
    </div>
  );
}
