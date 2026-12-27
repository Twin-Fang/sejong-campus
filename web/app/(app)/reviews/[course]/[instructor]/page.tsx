"use client";

import Link from "next/link";
import { useParams } from "next/navigation";
import { useEffect, useState } from "react";
import { Icon } from "@/components/Icon";
import c from "@/components/review/courseReview.module.css";
import s from "@/components/review/review.module.css";
import { CourseOverview } from "@/components/review/CourseOverview";
import { CourseSummary } from "@/components/review/CourseSummary";
import { NextCourses } from "@/components/review/NextCourses";
import { ReviewItem } from "@/components/review/ReviewItem";
import { CourseReviewsSkeleton } from "@/components/review/ReviewSkeleton";
import { ReviewTop } from "@/components/review/ReviewTop";
import { LoadFailed } from "@/components/state/AppStates";
import { ApiError, getCourseReviews, getWritableCourses, type CourseReview } from "@/lib/api";
import { findCourseName } from "@/lib/courseReview";
import { toastError } from "@/lib/toast";
import { useLoad } from "@/lib/useLoad";

const messageOf = (err: unknown) => (err instanceof ApiError ? err.message : "잠시 뒤 다시 시도해 주세요.");

/** 한 강의(과목과 교수)의 강의평. 좋아요가 많은 글부터 보인다. */
export default function CourseReviewsPage() {
  const params = useParams<{ course: string; instructor: string }>();
  const course = decodeURIComponent(params.course), instructor = decodeURIComponent(params.instructor);
  const [found, setFound] = useState<{ name: string; rows: CourseReview[]; total: number; pages: number; next: number } | null>(null);
  const [error, setError] = useState("");
  const [version, setVersion] = useState(0);
  // 받지 못하면 쓰기 단추만 빠진다. 강의평 첫 화면에서도 쓸 수 있다
  const canWrite = useLoad(getWritableCourses).value?.courses.some((it) => it.courseNumber === course && !it.reviewed);
  useEffect(() => {
    let alive = true;
    async function load() {
      const { content, page } = await getCourseReviews(course, instructor);
      // 이름까지 찾은 뒤에 그려 학수번호가 잠깐 보이지 않게 한다. 이름을 찾지 못해도 화면은 연다
      const name = content[0]?.courseName ?? await findCourseName(course).catch(() => undefined) ?? course;
      if (alive) setFound({ name, rows: content, total: page.totalElements, pages: page.totalPages, next: 1 });
    }
    load().catch((err) => { if (alive) setError(messageOf(err)); });
    return () => { alive = false; };
  }, [course, instructor, version]);

  if (error) return <LoadFailed title="강의평을 불러오지 못했어요" desc={error} />;
  if (!found) return <CourseReviewsSkeleton />;
  async function more() {
    try {
      const { content } = await getCourseReviews(course, instructor, found!.next);
      setFound({ ...found!, next: found!.next + 1, rows: [...found!.rows, ...content] });
    } catch (err) {
      toastError(messageOf(err));
    }
  }
  return (
    <div className={s.page}>
      <ReviewTop>{found.name}<small>{instructor} 교수님</small></ReviewTop>
      <CourseSummary key={version} course={course} instructor={instructor} />
      <CourseOverview courseNumber={course} />
      {found.total ? null : <p className={s.count}>아직 볼 수 있는 강의평이 없어요.</p>}
      <ul className={c.reviews}>{found.rows.map((it) => <ReviewItem key={it.id} review={it} onChange={() => setVersion((n) => n + 1)} />)}</ul>
      {found.next < found.pages ? <button type="button" className={c.more} onClick={() => void more()}>강의평 더 보기</button> : null}
      <NextCourses course={course} instructor={instructor} />
      {canWrite ? <Link href={`/reviews/write?course=${encodeURIComponent(course)}`} className={c.write}><Icon name="pen" size={18} />강의평 쓰기</Link> : null}
    </div>
  );
}
