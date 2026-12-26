"use client";

import Link from "next/link";
import { use, useCallback, useEffect, useState } from "react";
import { useGoBack } from "@/components/BackLink";
import { Button } from "@/components/Button";
import c from "@/components/community/community.module.css";
import { Icon } from "@/components/Icon";
import m from "@/components/market/market.module.css";
import { useAskLeave } from "@/components/meet/useAskLeave";
import { TextField } from "@/components/TextField";
import ui from "@/components/ui.module.css";
import { cancelRecruitForm, getRecruitForm, sendRecruitForm, type RecruitForm, type RecruitQuestion } from "@/lib/api";
import { resultLabel } from "@/lib/club";
import { attempt, didAgo } from "@/lib/community";
import { useKept } from "@/lib/kept";
import { md, periodLabel } from "@/lib/notice";
import { toast } from "@/lib/toast";
import { useLoad } from "@/lib/useLoad";
import { Answers } from "../../../Answers";
import s from "../../../clubs.module.css";
import { ClubFailed } from "../../../ClubFailed";
import { ClubRowsSkeleton } from "../../../ClubSkeleton";
import { useConfirm } from "../../../useConfirm";

type Values = Record<string, string[]>;

function Question({ question: { id, content, kind, options, required }, values, onChange }: { question: RecruitQuestion; values: string[]; onChange: (values: string[]) => void }) {
  const label = required ? content : `${content} (답하지 않아도 돼요)`, write = (text: string) => onChange(text ? [text] : []);
  if (kind === "SHORT_TEXT") return <TextField label={label} maxLength={100} value={values[0] ?? ""} onChange={(e) => write(e.target.value)} />;
  if (kind === "LONG_TEXT") return <label className={m.area}>{label}<textarea rows={6} maxLength={1000} value={values[0] ?? ""} onChange={(e) => write(e.target.value)} /></label>;
  // 꼭 답하지 않아도 되는 질문은 고른 것을 다시 풀 수 있어야 해서 라디오 대신 체크로 둔다
  const many = kind === "MULTIPLE_CHOICE";
  return (
    <fieldset className={s.options} style={{ marginTop: 20 }}>
      <legend>{label}{many ? " · 여러 개 고를 수 있어요" : required ? "" : " · 하나만 고를 수 있어요"}</legend>
      {options.map((it) => <label key={it} className={s.option}><input type={many || !required ? "checkbox" : "radio"} name={id} checked={values.includes(it)} onChange={(e) => onChange(!e.target.checked ? values.filter((value) => value !== it) : many ? [...values, it] : [it])} /><span>{it}</span></label>)}
    </fieldset>
  );
}

/** 지원서를 쓰거나 고친다. 적은 것이 있는지는 onDirty로 알린다 */
function Write({ form, onDirty, onDone, onClose }: { form: RecruitForm; onDirty: (dirty: boolean) => void; onDone: (message: string) => void; onClose?: () => void }) {
  const { clubId, postId, questions, application } = form, [first] = useState<Values>(() => Object.fromEntries(application?.answers.map((it) => [it.questionId, it.values]) ?? []));
  const [answers, setAnswers] = useKept("answers", first), [sending, setSending] = useState(false);
  const dirty = !sending && JSON.stringify(answers) !== JSON.stringify(first);
  useEffect(() => { onDirty(dirty); return () => onDirty(false); }, [dirty, onDirty]);
  const ready = questions.every((it) => !it.required || answers[it.id]?.some((value) => value.trim())) && !sending;
  async function send(e: React.FormEvent) {
    e.preventDefault();
    if (!ready) return;
    setSending(true);
    if (await attempt(() => sendRecruitForm(clubId, postId, questions.map((it) => ({ questionId: it.id, values: answers[it.id] ?? [] })), !!application))) onDone(application ? "지원서를 고쳤어요" : "지원했어요");
    else setSending(false);
  }
  return (
    <form className={s.section} onSubmit={(e) => void send(e)}>
      <h2>{questions.length ? "질문" : "지원하기"}</h2>
      {questions.length ? <div className={m.form}>{questions.map((it) => <Question key={it.id} question={it} values={answers[it.id] ?? []} onChange={(values) => setAnswers({ ...answers, [it.id]: values })} />)}</div> : <p className={s.note}>따로 답할 질문이 없어요. 바로 지원할 수 있어요.</p>}
      <div className={c.dock}>
        <Button type="submit" variant="main" disabled={!ready}>{sending ? "보내고 있어요" : application ? "고친 지원서 저장하기" : "지원하기"}</Button>
        {onClose ? <Button variant="link" onClick={onClose}>고치지 않고 닫기</Button> : null}
      </div>
    </form>
  );
}

function stateOf({ application, joined, recruitStatus, startsOn }: RecruitForm): string {
  if (application) return resultLabel(application.result);
  if (joined) return "이미 이 동아리의 부원이에요";
  return recruitStatus === "UPCOMING" ? `${md(startsOn)}부터 지원할 수 있어요` : recruitStatus === "CLOSED" ? "모집이 끝났어요" : "";
}

/** 동아리에 지원하고, 낸 지원서와 결과를 본다 */
export default function RecruitPage({ params }: { params: Promise<{ id: string; postId: string }> }) {
  const { id, postId } = use(params), { value: form, failure, retry } = useLoad(useCallback(() => getRecruitForm(id, postId), [id, postId]));
  const [editing, setEditing] = useState(false), [dirty, setDirty] = useState(false), { ask, dialog } = useConfirm(), goBack = useGoBack(`/clubs/${id}`);
  const leave = useAskLeave(dirty, editing ? "저장하지 않고 나갈까요?" : "지원하지 않고 나갈까요?", editing ? "고친 답이 사라져요." : "적은 답이 사라져요.");
  if (failure) return <ClubFailed failure={failure} what="모집 글을" />;
  if (!form) return <ClubRowsSkeleton />;
  const { applicant, application } = form, state = stateOf(form);
  const done = (message: string) => { setEditing(false); toast(message); retry(); };
  const cancel = () => ask({ title: "지원을 취소할까요?", desc: "낸 지원서를 지워요. 모집이 끝나기 전에는 다시 지원할 수 있어요.", label: "취소하기", run: async () => { if (await attempt(() => cancelRecruitForm(id, postId))) done("지원을 취소했어요"); } });
  return (
    <div className={s.page}>
      <button type="button" className={`${c.back} hit`} onClick={() => leave.ask(goBack)}><Icon name="arrow" />뒤로</button>
      <h1>{form.title}</h1>
      <p className={s.note}><Link href={`/clubs/${id}`}>{form.clubName}</Link> · {form.endsOn ? periodLabel(form.startsOn, form.endsOn) : "언제든 지원할 수 있어요"}</p>
      {state ? (
        <section className={s.section} role="status">
          <h2 className={application?.result === "ACCEPTED" ? s.hot : undefined}>{state}</h2>
          {application?.result === "ACCEPTED" ? <><p className={s.note}>이제 {form.clubName} 부원이에요. 공지와 행사를 확인해 보세요.</p><div className={s.acts}><Link href={`/clubs/${id}`} className={ui.btn}>동아리 보기</Link></div></>
            : application ? <p className={s.note}>{didAgo(application.submittedAt, "지원했어요.")}{application.result ? "" : " 결과가 나오면 알려 드려요."}</p> : null}
        </section>
      ) : null}
      {form.canApply || application ? (
        <section className={s.section}>
          <h2>내 정보</h2>
          <p className={s.note}>지원하면 운영진에게 이 정보와 답이 함께 보여요.</p>
          <dl className={s.facts}>{[["학번", applicant.studentId], ["이름", applicant.name], ["학과", applicant.major], ["학년", applicant.grade && `${applicant.grade}학년`]].map(([name, value]) => value ? <div key={name}><dt>{name}</dt><dd>{value}</dd></div> : null)}</dl>
        </section>
      ) : null}
      {form.canApply || editing ? <Write form={form} onDirty={setDirty} onDone={done} onClose={editing ? () => leave.ask(() => setEditing(false)) : undefined} /> : application ? (
        <section className={s.section}>
          <h2>내가 쓴 답</h2>
          {form.questions.length ? <Answers answers={form.questions.map((question) => ({ question, values: application.answers.find((it) => it.questionId === question.id)?.values ?? [] }))} /> : <p className={s.note}>따로 답할 질문이 없었어요.</p>}
          <div className={s.acts}>{application.canEdit && form.questions.length ? <Button onClick={() => setEditing(true)}>지원서 고치기</Button> : null}{application.canCancel ? <Button onClick={cancel}>지원 취소하기</Button> : null}</div>
        </section>
      ) : null}
      {dialog}
      {leave.dialog}
    </div>
  );
}
