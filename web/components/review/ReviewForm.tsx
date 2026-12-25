"use client";

import { useState, type FormEvent } from "react";
import { Button } from "@/components/Button";
import { Chip } from "@/components/Chip";
import { LeaveGuard, leaveWith } from "@/components/LeaveGuard";
import { ApiError, type CourseReviewInput, type ExamStyle, type Workload } from "@/lib/api";
import { EXAMS, WORKLOADS } from "@/lib/courseReview";
import { useKept } from "@/lib/kept";
import { toastError } from "@/lib/toast";
import { InstructorField } from "./InstructorField";
import s from "./review.module.css";

/** 강의평 쓰기와 고치기. */
export function ReviewForm({ courseNumber, first, submitLabel, onSubmit, onCancel }: { courseNumber: string; first?: CourseReviewInput; submitLabel: string; onSubmit: (body: CourseReviewInput) => Promise<void>; onCancel: () => void }) {
  const [instructor, setInstructor] = useKept(`${courseNumber} instructor`, first?.instructor ?? "");
  const [rating, setRating] = useKept(`${courseNumber} rating`, first?.rating ?? 0);
  const [workload, setWorkload] = useKept<Workload | null>(`${courseNumber} workload`, first?.workload ?? null);
  const [exam, setExam] = useKept<ExamStyle | null>(`${courseNumber} exam`, first?.exam ?? null);
  const [content, setContent] = useKept(`${courseNumber} content`, first?.content ?? "");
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
      await onSubmit({ courseNumber, instructor: instructor.trim(), rating, workload, exam, content: content.trim() });
    } catch (err) {
      toastError(err instanceof ApiError ? err.message : "지금은 저장하지 못했어요. 잠시 뒤 다시 시도해 주세요.");
      setBusy(false);
    }
  }
  return (
    <form className={s.form} noValidate onSubmit={(e) => void submit(e)}>
      {/* 교수가 한 명이면 저절로 골라져 고칠 때만 견준다 */}
      <LeaveGuard now={[rating, workload, exam, content, first && instructor]} from={[first?.rating ?? 0, first?.workload ?? null, first?.exam ?? null, first?.content ?? "", first?.instructor]} />
      <div {...field(instructor.trim())}>
        <InstructorField courseNumber={courseNumber} value={instructor} onChange={setInstructor} />
        {why(instructor.trim(), "교수님을 알려 주세요.")}
      </div>
      <fieldset {...field(rating)}>
        <legend>수업은 어땠어요?</legend>
        <p className={s.rate}>
          {[1, 2, 3, 4, 5].map((n) => <button key={n} type="button" aria-label={`${n}점`} aria-pressed={rating === n} data-on={n <= rating ? "" : undefined} onClick={() => setRating(n)}>★</button>)}
        </p>
        {why(rating, "별점을 골라 주세요.")}
      </fieldset>
      <fieldset {...field(workload)}><legend>과제</legend><p>{WORKLOADS.map(([key, label]) => <Chip key={key} selected={workload === key} onClick={() => setWorkload(key)}>{label}</Chip>)}</p>{why(workload, "과제가 얼마나 많았는지 골라 주세요.")}</fieldset>
      <fieldset {...field(exam)}><legend>시험</legend><p>{EXAMS.map(([key, label]) => <Chip key={key} selected={exam === key} onClick={() => setExam(key)}>{label}</Chip>)}</p>{why(exam, "시험을 몇 번 봤는지 골라 주세요.")}</fieldset>
      <div {...field(content.trim())}>
        <label className={s.text}>어떤 수업이었어요?<textarea rows={5} maxLength={500} value={content} onChange={(e) => setContent(e.target.value)} /><small>{content.length} / 500</small></label>
        {why(content.trim(), "어떤 수업이었는지 적어 주세요.")}
      </div>
      <Button variant="main" type="submit" disabled={busy}>{submitLabel}</Button>
      <Button variant="link" onClick={() => leaveWith(onCancel)}>닫기</Button>
    </form>
  );
}
