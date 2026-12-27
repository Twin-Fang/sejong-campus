"use client";

import { useState, type FormEvent } from "react";
import { Button } from "@/components/Button";
import { Chip } from "@/components/Chip";
import { LeaveGuard, leaveWith } from "@/components/LeaveGuard";
import { ApiError, getWritableCourses, type Attendance, type CourseReview, type CourseReviewInput, type ExamStyle, type Grading, type Teamwork, type Term, type Workload } from "@/lib/api";
import { ATTENDANCES, EXAMS, GRADINGS, TEAMWORKS, termLabel, WORKLOADS } from "@/lib/courseReview";
import { useKept } from "@/lib/kept";
import { toastError } from "@/lib/toast";
import { useLoad } from "@/lib/useLoad";
import { InstructorField } from "./InstructorField";
import { Star } from "./StarRow";
import s from "./courseReview.module.css";

const keyOf = (term: Term) => `${term.year}-${term.code}`;

/** 고르지 않아도 되는 항목. 고른 것을 다시 누르면 푼다. */
function Choice<T extends string>({ title, options, value, onChange }: { title: string; options: [T, string][]; value: T | null; onChange: (value: T | null) => void }) {
  return <fieldset><legend>{title}<small>고르지 않아도 돼요</small></legend><p>{options.map(([key, label]) => <Chip key={key} selected={value === key} onClick={() => onChange(value === key ? null : key)}>{label}</Chip>)}</p></fieldset>;
}

/** 강의평 쓰기와 고치기. takenIn은 새로 쓸 때 미리 골라 둘 수강 학기다. */
export function ReviewForm({ courseNumber, first, takenIn = first?.term ?? null, submitLabel, onSubmit, onCancel }: { courseNumber: string; first?: CourseReview; takenIn?: Term | null; submitLabel: string; onSubmit: (body: CourseReviewInput) => Promise<void>; onCancel: () => void }) {
  const [instructor, setInstructor] = useKept(`${courseNumber} instructor`, first?.instructor ?? "");
  const [rating, setRating] = useKept(`${courseNumber} rating`, first?.rating ?? 0);
  const [workload, setWorkload] = useKept<Workload | null>(`${courseNumber} workload`, first?.workload ?? null);
  const [exam, setExam] = useKept<ExamStyle | null>(`${courseNumber} exam`, first?.exam ?? null);
  const [content, setContent] = useKept(`${courseNumber} content`, first?.content ?? "");
  const [teamwork, setTeamwork] = useKept<Teamwork | null>(`${courseNumber} teamwork`, first?.teamwork ?? null);
  const [grading, setGrading] = useKept<Grading | null>(`${courseNumber} grading`, first?.grading ?? null);
  const [attendance, setAttendance] = useKept<Attendance | null>(`${courseNumber} attendance`, first?.attendance ?? null);
  const [term, setTerm] = useKept<Term | null>(`${courseNumber} term`, takenIn);
  // 학기는 고르지 않아도 되는 값이라, 받지 못하면 이미 고른 학기만 보인다
  const received = useLoad(getWritableCourses).value?.terms ?? [];
  const terms = term && !received.some((it) => keyOf(it) === keyOf(term)) ? [term, ...received] : received;
  const [busy, setBusy] = useState(false), [tried, setTried] = useState(false);
  const field = (filled: unknown) => ({ "data-missing": filled ? undefined : "" });
  const why = (filled: unknown, message: string) => (tried && !filled ? <p className={s.missing} role="alert">{message}</p> : null);

  async function submit(e: FormEvent<HTMLFormElement>) {
    e.preventDefault();
    const missing = e.currentTarget.querySelector("[data-missing]");
    if (missing || !rating || !workload || !exam) {
      setTried(true);
      missing?.scrollIntoView({ block: "center", behavior: "smooth" });
      missing?.querySelector<HTMLElement>("button, input, select, textarea")?.focus({ preventScroll: true });
      return;
    }
    setBusy(true);
    try {
      await onSubmit({ courseNumber, instructor: instructor.trim(), rating, workload, exam, content: content.trim(), teamwork, grading, attendance, term: term && { year: term.year, code: term.code } });
    } catch (err) {
      toastError(err instanceof ApiError ? err.message : "지금은 저장하지 못했어요. 잠시 뒤 다시 시도해 주세요.");
      setBusy(false);
    }
  }
  return (
    <form className={s.form} noValidate onSubmit={(e) => void submit(e)}>
      {/* 교수가 한 명이면 저절로 골라져 고칠 때만 견준다 */}
      <LeaveGuard now={[rating, workload, exam, content, teamwork, grading, attendance, term && keyOf(term), first && instructor]} from={[first?.rating ?? 0, first?.workload ?? null, first?.exam ?? null, first?.content ?? "", first?.teamwork ?? null, first?.grading ?? null, first?.attendance ?? null, takenIn && keyOf(takenIn), first?.instructor]} />
      <div {...field(instructor.trim())}>
        <InstructorField courseNumber={courseNumber} value={instructor} onChange={setInstructor} />
        {why(instructor.trim(), "교수님을 알려 주세요.")}
      </div>
      <fieldset {...field(rating)}>
        <legend className={s.hide}>수업은 어땠어요?</legend>
        <p className={s.rate}>
          {[1, 2, 3, 4, 5].map((n) => <button key={n} type="button" aria-label={`${n}점`} aria-pressed={rating === n} data-on={n <= rating ? "" : undefined} onClick={() => setRating(n)}><Star size={29} /></button>)}
          <span aria-hidden="true">{rating} / 5</span>
        </p>
        {why(rating, "별점을 골라 주세요.")}
      </fieldset>
      <div className={s.text} {...field(content.trim())}>
        <textarea aria-label="어떤 수업이었어요?" placeholder="어떤 수업이었어요?" maxLength={500} value={content} onChange={(e) => setContent(e.target.value)} /><small>{content.length} / 500</small>
        {why(content.trim(), "어떤 수업이었는지 적어 주세요.")}
      </div>
      {terms.length ? (
        <label className={s.term}>언제 들었어요?
          <select value={term ? keyOf(term) : ""} onChange={(e) => setTerm(terms.find((it) => keyOf(it) === e.target.value) ?? null)}><option value="">고르지 않을게요</option>{terms.map((it) => <option key={keyOf(it)} value={keyOf(it)}>{termLabel(it)}</option>)}</select>
        </label>
      ) : null}
      <fieldset {...field(workload)}><legend>과제는 어땠어요?</legend><p>{WORKLOADS.map(([key, label]) => <Chip key={key} selected={workload === key} onClick={() => setWorkload(key)}>{label}</Chip>)}</p>{why(workload, "과제가 얼마나 많았는지 골라 주세요.")}</fieldset>
      <Choice title="조모임은 어땠어요?" options={TEAMWORKS} value={teamwork} onChange={setTeamwork} />
      <Choice title="성적은 어떻게 줘요?" options={GRADINGS} value={grading} onChange={setGrading} />
      <Choice title="출석은 어떻게 확인해요?" options={ATTENDANCES} value={attendance} onChange={setAttendance} />
      <fieldset {...field(exam)}><legend>시험은 몇 번 봐요?</legend><p>{EXAMS.map(([key, label]) => <Chip key={key} selected={exam === key} onClick={() => setExam(key)}>{label}</Chip>)}</p>{why(exam, "시험을 몇 번 봤는지 골라 주세요.")}</fieldset>
      <Button variant="main" type="submit" disabled={busy}>{submitLabel}</Button>
      <Button variant="link" onClick={() => leaveWith(onCancel)}>닫기</Button>
    </form>
  );
}
