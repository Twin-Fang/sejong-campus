"use client";

import { useEffect, useState, type FormEvent } from "react";
import { Button } from "@/components/Button";
import { Chip } from "@/components/Chip";
import { TextField } from "@/components/TextField";
import { ApiError, getInstructors, type CourseReviewInput, type ExamStyle, type Workload } from "@/lib/api";
import { EXAMS, WORKLOADS } from "@/lib/courseReview";
import { toast } from "@/lib/toast";
import ui from "@/components/ui.module.css";
import s from "./review.module.css";

const MANY = 6;

/** 강의평 쓰기와 고치기. 교수는 그 학기에 열린 분반에서 고르고, 학교에서 받지 못했으면 직접 적는다. */
export function ReviewForm({ courseNumber, first, submitLabel, onSubmit, onCancel }: { courseNumber: string; first?: CourseReviewInput; submitLabel: string; onSubmit: (body: CourseReviewInput) => Promise<void>; onCancel: () => void }) {
  const [instructors, setInstructors] = useState<string[] | null>(null);
  const [instructor, setInstructor] = useState(first?.instructor ?? "");
  const [rating, setRating] = useState(first?.rating ?? 0);
  const [workload, setWorkload] = useState<Workload | null>(first?.workload ?? null);
  const [exam, setExam] = useState<ExamStyle | null>(first?.exam ?? null);
  const [content, setContent] = useState(first?.content ?? "");
  const [busy, setBusy] = useState(false);
  useEffect(() => {
    let alive = true;
    getInstructors(courseNumber).catch(() => []).then((found) => {
      if (!alive) return;
      setInstructors(found);
      if (found.length === 1) setInstructor(found[0]);
    });
    return () => { alive = false; };
  }, [courseNumber]);

  async function submit(e: FormEvent) {
    e.preventDefault();
    if (!rating || !workload || !exam) return;
    setBusy(true);
    try {
      await onSubmit({ courseNumber, instructor: instructor.trim(), rating, workload, exam, content: content.trim() });
    } catch (err) {
      toast(err instanceof ApiError ? err.message : "지금은 저장하지 못했어요. 잠시 뒤 다시 시도해 주세요.");
      setBusy(false);
    }
  }
  const ready = instructor.trim() && rating && workload && exam && content.trim();
  return (
    <form className={s.form} onSubmit={(e) => void submit(e)}>
      {!instructors ? <p role="status">교수님을 불러오고 있어요</p>
        : instructors.length > MANY ? (
          <label className={ui.field}>교수님<select value={instructor} onChange={(e) => setInstructor(e.target.value)}><option value="" disabled>골라 주세요</option>{instructors.map((it) => <option key={it}>{it}</option>)}</select></label>
        ) : instructors.length ? (
          <fieldset><legend>교수님</legend><p>{instructors.map((it) => <Chip key={it} selected={instructor === it} onClick={() => setInstructor(it)}>{it}</Chip>)}</p></fieldset>
        ) : <TextField label="교수님" value={instructor} maxLength={50} onChange={(e) => setInstructor(e.target.value)} />}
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
      <Button variant="link" onClick={onCancel}>닫기</Button>
    </form>
  );
}
