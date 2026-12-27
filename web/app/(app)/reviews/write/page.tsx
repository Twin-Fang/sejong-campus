"use client";

import Link from "next/link";
import { useRouter, useSearchParams } from "next/navigation";
import { Suspense, useEffect, useState } from "react";
import { useGoBack } from "@/components/BackLink";
import s from "@/components/review/review.module.css";
import { ReviewForm } from "@/components/review/ReviewForm";
import { CoursePickSkeleton } from "@/components/review/ReviewSkeleton";
import { ReviewTop } from "@/components/review/ReviewTop";
import { LoadFailed } from "@/components/state/AppStates";
import ui from "@/components/ui.module.css";
import { ApiError, createCourseReview, getWritableCourses, type WritableCourses } from "@/lib/api";
import { coursePath } from "@/lib/courseReview";
import { toast } from "@/lib/toast";

function WriteReview() {
  const router = useRouter(), goBack = useGoBack("/reviews"), asked = useSearchParams().get("course");
  const [found, setFound] = useState<WritableCourses | null>(null);
  const [chosen, setChosen] = useState<WritableCourses["courses"][number] | null>(null);
  const [error, setError] = useState("");
  useEffect(() => { getWritableCourses().then(setFound, (err) => setError(err instanceof ApiError ? err.message : "잠시 뒤 다시 시도해 주세요.")); }, []);

  if (error) return <LoadFailed title="들은 과목을 불러오지 못했어요" desc={error} />;
  if (!found) return <CoursePickSkeleton title="어떤 수업을 들었어요?" />;
  // 과목을 골라 들어왔으면 바로 쓴다
  const picked = chosen ?? found.courses.find((it) => it.courseNumber === asked && !it.reviewed);
  if (picked) {
    return (
      <div className={s.page}>
        <ReviewTop>{picked.name}<small>{picked.termName}</small></ReviewTop>
        <ReviewForm courseNumber={picked.courseNumber} takenIn={picked.term} submitLabel="강의평 올리기" onCancel={() => (chosen ? setChosen(null) : goBack())}
          onSubmit={async (body) => { await createCourseReview(body); toast("강의평을 올렸어요"); router.replace(coursePath(body.courseNumber, body.instructor)); }} />
      </div>
    );
  }
  return (
    <div className={s.page}>
      <ReviewTop>어떤 수업을 들었어요?</ReviewTop>
      {!found.received ? <>
        <p className={s.about}>학교에서 성적과 시간표를 받으면 들은 과목에 강의평을 쓸 수 있어요.</p>
        <Link href="/me#grades" className={`${ui.btn} ${ui.main} ${s.go}`}>성적과 시간표 받기</Link>
      </> : found.courses.length ? (
        <ul className={s.list}>
          {found.courses.map((it) => (
            <li key={it.courseNumber}>
              <button type="button" className={s.course} disabled={it.reviewed} onClick={() => setChosen(it)}>
                <span><b>{it.name}</b><small>{it.termName}</small></span>{it.reviewed ? <small>이미 썼어요</small> : null}
              </button>
            </li>
          ))}
        </ul>
      ) : <p className={s.about}>수업을 들으면 여기에서 고를 수 있어요.</p>}
    </div>
  );
}

/** 강의평 쓰기. 들은 과목을 고른 다음 쓴다. 주소에 과목이 있으면 고르는 화면을 건너뛴다. */
export default function WriteReviewPage() {
  return <Suspense><WriteReview /></Suspense>;
}
