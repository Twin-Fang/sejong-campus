"use client";

import Link from "next/link";
import { useEffect, useState, type FormEvent } from "react";
import { Button } from "@/components/Button";
import { SchoolConnect } from "@/components/classroom/SchoolConnect";
import { useSchool } from "@/components/classroom/useSchool";
import { Icon } from "@/components/Icon";
import s from "@/components/review/review.module.css";
import { CourseRowsSkeleton } from "@/components/review/ReviewSkeleton";
import { LoadFailed } from "@/components/state/AppStates";
import { draftEvaluation, getEvaluationForm, type EvaluationCourse, type EvaluationDraft, type EvaluationForm } from "@/lib/api";
import { courseKey, loadPrefix, OPINION_MIN, opinionLength, withPrefix, type EvaluationInput } from "@/lib/evaluation";
import { useKept } from "@/lib/kept";
import e from "./evaluation.module.css";

type Props = { course: EvaluationCourse; first?: EvaluationInput; /** 고친 것이 있는지 */ onDirty: (dirty: boolean) => void; onBack: () => void; onConfirm: (input: EvaluationInput) => void };
type Loaded = { form: EvaluationForm; draft: EvaluationDraft | null };

/** 과목 하나의 문항과 의견. 여기서는 확인만 하고 학교에 보내지 않는다. */
export function EvaluationCourseForm(props: Props) {
  const { course, first, onBack } = props;
  const { data, error, disconnected, reload } = useSchool<Loaded>(async () => {
    const form = await getEvaluationForm(course);
    // 초안은 거들 뿐이라 만들지 못해도 직접 답할 수 있다
    const draft = form.reviewed && !first ? await draftEvaluation(course).catch(() => null) : null;
    return { form, draft };
  }, courseKey(course));
  useEffect(() => { window.scrollTo(0, 0); }, []);
  if (disconnected) return <SchoolConnect onConnected={reload} />;
  if (error) return <LoadFailed title="문항을 불러오지 못했어요" desc={error} />;
  return (
    <div className={s.page}>
      <button type="button" className={`${s.back} hit`} onClick={onBack}><Icon name="arrow" />뒤로</button>
      <h1>{course.name}</h1>
      {data ? <Fields {...props} {...data} /> : <><p className={s.about} role="status">문항을 불러오고 있어요</p><CourseRowsSkeleton tail="4em" /></>}
    </div>
  );
}

function start({ course, form, draft, first }: Props & Loaded): EvaluationInput {
  if (first) return first;
  const prefix = loadPrefix();
  return {
    surveys: form.surveys.map(({ instructor, written }) => ({
      instructor, written: written.map(() => ""),
      answers: Object.fromEntries(draft?.surveys.find((it) => it.instructor === instructor)?.answers.map((it) => [it.number, it.value]) ?? []),
    })),
    opinion: course.opinion === "LEFT"
      ? { good: withPrefix(prefix.good, draft?.good ?? ""), improve: withPrefix(prefix.improve, draft?.improve ?? ""), extra: "", secret: true, anonymous: true } : null,
  };
}

function Fields(props: Props & Loaded) {
  const { course, form, draft, onDirty, onConfirm } = props, [begin] = useState(() => start(props));
  const [input, setInput] = useKept<EvaluationInput>(`${courseKey(props.course)} input`, begin), dirty = JSON.stringify(input) !== JSON.stringify(begin);
  useEffect(() => { onDirty(dirty); return () => onDirty(false); }, [dirty, onDirty]);
  const { surveys, opinion } = input;
  const setSurvey = (index: number, change: Partial<EvaluationInput["surveys"][number]>) => setInput({ ...input, surveys: surveys.map((it, i) => (i === index ? { ...it, ...change } : it)) });
  const setOpinion = (change: Partial<NonNullable<EvaluationInput["opinion"]>>) => opinion && setInput({ ...input, opinion: { ...opinion, ...change } });
  const empty = form.surveys.reduce((sum, it, i) => sum + it.questions.filter((question) => !surveys[i].answers[question.number]).length, 0);
  const short = !!opinion && (opinionLength(opinion.good) < OPINION_MIN || opinionLength(opinion.improve) < OPINION_MIN);

  function submit(event: FormEvent) {
    event.preventDefault();
    onConfirm(input);
  }
  return (
    <form className={s.form} onSubmit={submit}>
      <p className={e.note}>
        {draft ? "내 강의평으로 채울 수 있는 답만 넣었어요. 하나씩 확인하고 나머지를 골라 주세요."
          : form.reviewed ? "답을 확인하고 나머지를 채워 주세요."
          : <><Link href="/reviews/write">강의평을 먼저 쓰면</Link> 답과 의견의 초안을 채워 드려요. 바로 답해도 돼요.</>}
      </p>
      {form.surveys.map((survey, index) => (
        <section key={survey.instructor} className={e.survey}>
          <h2>강의평가 · {survey.instructor} 교수님</h2>
          {survey.questions.map((question) => (
            <fieldset key={question.number}>
              <legend>{question.number}. {question.text}</legend>
              <div className={e.options}>
                {question.options.map((option) => (
                  <label key={option.value}>
                    <input type="radio" name={`${index}-${question.number}`} checked={surveys[index].answers[question.number] === option.value}
                      onChange={() => setSurvey(index, { answers: { ...surveys[index].answers, [question.number]: option.value } })} />{option.label}
                  </label>
                ))}
              </div>
            </fieldset>
          ))}
          {survey.written.map((text, i) => (
            <label key={text} className={s.text}>{text}<textarea rows={3} maxLength={500} value={surveys[index].written[i]}
              onChange={(it) => setSurvey(index, { written: surveys[index].written.map((old, at) => (at === i ? it.target.value : old)) })} /></label>
          ))}
        </section>
      ))}
      {opinion ? (
        <section className={e.survey}>
          <h2>강의의견</h2>
          <OpinionText label="좋았던 점" value={opinion.good} onChange={(good) => setOpinion({ good })} />
          <OpinionText label="개선할 점" value={opinion.improve} onChange={(improve) => setOpinion({ improve })} />
          <label className={s.text}>더 하고 싶은 말 (안 써도 돼요)<textarea rows={2} maxLength={1000} value={opinion.extra} onChange={(it) => setOpinion({ extra: it.target.value })} /></label>
          <label className={e.check}><input type="checkbox" checked={opinion.secret} onChange={(it) => setOpinion({ secret: it.target.checked })} />비밀글로 쓰기<small>교수님과 나만 볼 수 있어요</small></label>
          <label className={e.check}><input type="checkbox" checked={opinion.anonymous} onChange={(it) => setOpinion({ anonymous: it.target.checked })} />실명 숨기기<small>등록한 뒤에 고치거나 지울 수 없어요</small></label>
          {opinion.secret && opinion.anonymous ? <p className={e.note}>둘 다 고르면 등록한 뒤에 나도 다시 볼 수 없어요.</p> : null}
          <p className={e.note}>세종캠퍼스에 쓴 강의평과 비슷하게 쓰면 누가 썼는지 알아볼 수 있어요.</p>
        </section>
      ) : null}
      <div>
        <p className={e.note} role="status">{empty ? `문항 ${empty}개를 더 골라 주세요.` : short ? `좋았던 점과 개선할 점을 빈칸 빼고 ${OPINION_MIN}자 넘게 적어 주세요.` : "아직 학교에 보내지 않아요. 목록에서 한 번에 등록해요."}</p>
        <Button variant="main" type="submit" disabled={empty > 0 || short}>{course.name} 확인했어요</Button>
      </div>
    </form>
  );
}

function OpinionText({ label, value, onChange }: { label: string; value: string; onChange: (value: string) => void }) {
  return <label className={s.text}>{label}<textarea rows={4} maxLength={1000} value={value} onChange={(it) => onChange(it.target.value)} /><small>{opinionLength(value)} / {OPINION_MIN}자 이상</small></label>;
}
