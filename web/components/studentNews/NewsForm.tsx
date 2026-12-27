"use client";

import Link from "next/link";
import { useState, type FormEvent } from "react";
import { useGoBack } from "@/components/BackLink";
import { Button } from "@/components/Button";
import { Chip } from "@/components/Chip";
import w from "@/app/(app)/clubs/clubs.module.css";
import c from "@/components/community/community.module.css";
import { Icon } from "@/components/Icon";
import m from "@/components/market/market.module.css";
import { useAskLeave } from "@/components/meet/useAskLeave";
import { StepBar } from "@/components/StepBar";
import { TextField } from "@/components/TextField";
import ui from "@/components/ui.module.css";
import { createStudentNews, putStudentNews, type MyClubs, type MyOfficial, type MyStudentNews } from "@/lib/api";
import { attempt, myLabel } from "@/lib/community";
import { useKept } from "@/lib/kept";
import { useMe } from "@/lib/me";
import { hostName, KINDS, MY_NEWS, NEWS_LIST } from "@/lib/studentNews";
import { linkError, periodError, toInput, uploadPoster, type Draft } from "./draft";
import { Poster } from "./Poster";
import { PosterPicker } from "./PosterPicker";
import s from "./studentNews.module.css";

type Fields = { draft: Draft; set: (next: Partial<Draft>) => void };
const STEPS = 3;

/** 누구 이름으로 올릴지는 처음 신청할 때만 고른다 */
function NameStep({ draft, set, clubs, groups, old }: Fields & { clubs: MyClubs["managed"]; groups: MyOfficial[]; old?: MyStudentNews }) {
  const me = useMe(), why = old && (old.status === "APPROVED" ? old.edit?.reason : old.reason);
  return (
    <>
      <h1>{old ? "어떤 소식이에요?" : "누구 이름으로 올릴까요?"}</h1>
      {why ? <p className={s.back}>{why}</p> : null}
      {old ? <p className={s.note}>{hostName(old.news.host)} 이름으로 올려요.</p> : (
        <fieldset className={s.by} aria-label="올릴 이름">
          <label><input type="radio" name="host" checked={!draft.clubId && !draft.groupId} onChange={() => set({ clubId: null, groupId: null })} /><span>{myLabel(me, "FULL")}<small>다른 학생에게 이렇게 보여요</small></span></label>
          {clubs.map((it) => <label key={it.clubId}><input type="radio" name="host" checked={draft.clubId === it.clubId} onChange={() => set({ clubId: it.clubId, groupId: null })} /><span>{it.name}<small>운영하는 동아리</small></span></label>)}
          {groups.map((it) => <label key={it.id}><input type="radio" name="host" checked={draft.groupId === it.id} onChange={() => set({ clubId: null, groupId: it.id })} /><span>{it.name}<small>맡은 단체 · 내 이름은 다른 학생에게 보이지 않아요</small></span></label>)}
        </fieldset>
      )}
      {old ? null : <h2 className={s.ask}>어떤 소식이에요?</h2>}
      <div className={s.kinds} style={old ? { marginTop: 20 } : undefined} role="group" aria-label="종류">{KINDS.map((it) => <Chip key={it.value} selected={draft.kind === it.value} onClick={() => set({ kind: it.value })}>{it.label}</Chip>)}</div>
    </>
  );
}

const PosterStep = ({ draft, set }: Fields) => (
  <>
    <h1>포스터를 올려 주세요</h1>
    <p className={s.note}>5장까지 올릴 수 있고, 첫 장이 목록에 보여요.</p>
    <PosterPicker posters={draft.posters} upload={uploadPoster} onChange={(posters) => set({ posters })} />
    <TextField label="제목" placeholder="겨울밤 작은 음악회" maxLength={60} value={draft.title} onChange={(e) => set({ title: e.target.value })} />
  </>
);

function WhenStep({ draft, set }: Fields) {
  const badPeriod = periodError(draft), badLink = linkError(draft);
  return (
    <>
      <h1>언제, 어디서 해요?</h1>
      <TextField label="시작하는 때" type="datetime-local" value={draft.startsAt} onChange={(e) => set({ startsAt: e.target.value })} />
      <TextField label="끝나는 때" type="datetime-local" min={draft.startsAt} value={draft.endsAt} onChange={(e) => set({ endsAt: e.target.value })} />
      {badPeriod ? <p className={m.error} role="alert">{badPeriod}</p> : null}
      <p className={s.note}>끝나는 때가 지나면 목록에서 내려가요.</p>
      <TextField label="장소 (없어도 돼요)" placeholder="학생회관 소극장" maxLength={100} value={draft.place} onChange={(e) => set({ place: e.target.value })} />
      <label className={m.area}>내용<textarea rows={6} maxLength={1000} placeholder="누가 올 수 있는지, 무엇을 하는지 적어 주세요" value={draft.description} onChange={(e) => set({ description: e.target.value })} /></label>
      <TextField label="링크 (없어도 돼요)" type="url" inputMode="url" placeholder="https://" maxLength={500} value={draft.linkUrl} onChange={(e) => set({ linkUrl: e.target.value })} />
      {badLink ? <p className={m.error} role="alert">{badLink}</p> : null}
    </>
  );
}

const Sent = ({ draft, live }: { draft: Draft; live: boolean }) => (
  <div className={`${s.page} ${s.sent}`}>
    <Poster src={draft.posters[0].url} alt="" />
    <h1>신청했어요</h1>
    <p>확인하고 나면 알려 드려요.<br />{live ? "그동안 고치기 전 소식이 보여요." : "그동안 다른 학생에게는 보이지 않아요."}</p>
    <div className={s.acts}><Link href={NEWS_LIST} replace className={ui.btn}>학생 소식 보기</Link><Link href={MY_NEWS} replace className={`${ui.btn} ${ui.danger}`}>내가 올린 소식</Link></div>
  </div>
);

/** 소식 올리기. old를 주면 고쳐서 다시 신청한다. 이름과 종류, 포스터와 제목, 때와 내용을 차례로 적는다 */
export function NewsForm({ first, clubs, groups, old }: { first: Draft; clubs: MyClubs["managed"]; groups: MyOfficial[]; old?: MyStudentNews }) {
  const [step, setStep] = useState(1), [draft, setDraft] = useKept("student-news", first), [sending, setSending] = useState(false), [sent, setSent] = useState(false), goBack = useGoBack(MY_NEWS);
  const { ask, dialog } = useAskLeave(draft !== first && !sending && !sent, "신청하지 않고 나갈까요?", "적은 내용이 사라져요.");
  // 포스터가 올라가는 동안에도 적을 수 있어 지금 값에 더한다
  const fields = { draft, set: (next: Partial<Draft>) => setDraft((now) => ({ ...now, ...next })) }, live = old?.status === "APPROVED";
  const ready = step === 1 ? draft.kind !== null : step === 2 ? draft.posters.length > 0 && !!draft.title.trim() : !!draft.startsAt && !!draft.endsAt && !periodError(draft) && !linkError(draft) && !!draft.description.trim();
  const go = (next: number) => { setStep(next); scrollTo(0, 0); };
  async function submit(e: FormEvent) {
    e.preventDefault();
    if (!ready || sending) return;
    if (step < STEPS) return go(step + 1);
    setSending(true);
    if (await attempt(() => (old ? putStudentNews(old.news.id, toInput(draft)) : createStudentNews(toInput(draft))))) { setSent(true); scrollTo(0, 0); }
    setSending(false);
  }
  if (sent) return <Sent draft={draft} live={live} />;
  return (
    <form className={`${c.form} ${m.form} ${w.write}`} onSubmit={(e) => void submit(e)}>
      <button type="button" className={`${c.back} hit`} onClick={() => (step > 1 ? go(step - 1) : ask(goBack))}><Icon name="arrow" />뒤로</button>
      <div className={s.steps}><StepBar step={step} total={STEPS} /></div>
      {step === 1 ? <NameStep {...fields} clubs={clubs} groups={groups} old={old} /> : step === 2 ? <PosterStep {...fields} /> : <WhenStep {...fields} />}
      <div className={c.dock}>
        {step === STEPS ? <p className={s.note} style={{ marginBottom: 10 }}>확인한 뒤에 올라가요. {live ? "그동안 고치기 전 소식이 보여요." : "그동안 다른 학생에게는 보이지 않아요."}</p> : null}
        <Button type="submit" variant="main" disabled={!ready || sending}>{step === 1 ? "포스터 올리기" : step === 2 ? "때와 장소 적기" : sending ? "신청하고 있어요" : old ? "다시 신청하기" : "올려 달라고 신청하기"}</Button>
      </div>
      {dialog}
    </form>
  );
}
