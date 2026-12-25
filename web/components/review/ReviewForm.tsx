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
  const [busy, setBusy] = useState(false);

  async function submit(e: FormEvent) {
    e.preventDefault();
    if (!rating || !workload || !exam) return;
    setBusy(true);
    try {
      await onSubmit({ courseNumber, instructor: instructor.trim(), rating, workload, exam, content: content.trim() });
    } catch (err) {
      toastError(err instanceof ApiError ? err.message : "지금은 저장하지 못했어요. 잠시 뒤 다시 시도해 주세요.");
      setBusy(false);
    }
  }
  const ready = instructor.trim() && rating && workload && exam && content.trim();
  return (
    <form className={s.form} onSubmit={(e) => void submit(e)}>
      {/* 교수가 한 명이면 저절로 골라져 고칠 때만 견준다 */}
      <LeaveGuard now={[rating, workload, exam, content, first && instructor]} from={[first?.rating ?? 0, first?.workload ?? null, first?.exam ?? null, first?.content ?? "", first?.instructor]} />
      <InstructorField courseNumber={courseNumber} value={instructor} onChange={setInstructor} />
      <fieldset>
        <legend>수업은 어땠어요?</legend>
        <p className={s.rate}>
          {[1, 2, 3, 4, 5].map((n) => <button key={n} type="button" aria-label={`${n}점`} aria-pressed={rating === n} data-on={n <= rating ? "" : undefined} onClick={() => setRating(n)}>★</button>)}
        </p>
      </fieldset>
      <fieldset><legend>과제</legend><p>{WORKLOADS.map(([key, label]) => <Chip key={key} selected={workload === key} onClick={() => setWorkload(key)}>{label}</Chip>)}</p></fieldset>
      <fieldset><legend>시험</legend><p>{EXAMS.map(([key, label]) => <Chip key={key} selected={exam === key} onClick={() => setExam(key)}>{label}</Chip>)}</p></fieldset>
      <label className={s.text}>어떤 수업이었어요?<textarea rows={5} maxLength={500} value={content} onChange={(e) => setContent(e.target.value)} /><small>{content.length} / 500</small></label>
      <Button variant="main" type="submit" disabled={!ready || busy}>{submitLabel}</Button>
      <Button variant="link" onClick={() => leaveWith(onCancel)}>닫기</Button>
    </form>
  );
}
