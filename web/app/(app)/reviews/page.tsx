"use client";

import Link from "next/link";
import { useEffect, useState } from "react";
import { BackLink } from "@/components/BackLink";
import { Button } from "@/components/Button";
import s from "@/components/review/review.module.css";
import { ReviewItem } from "@/components/review/ReviewItem";
import { CourseRowsSkeleton } from "@/components/review/ReviewSkeleton";
import { Stars } from "@/components/review/Stars";
import { Skeleton } from "@/components/Skeleton";
import sk from "@/components/Skeleton.module.css";
import { SectionFailed } from "@/components/state/AppStates";
import { TextField } from "@/components/TextField";
import ui from "@/components/ui.module.css";
import { ApiError, getMyCourseReviews, searchReviewedCourses, type CourseReview, type ReviewedCourse } from "@/lib/api";
import { coursePath } from "@/lib/courseReview";
import { toastError } from "@/lib/toast";

const TYPING_MS = 300;
const messageOf = (err: unknown) => (err instanceof ApiError ? err.message : "잠시 뒤 다시 시도해 주세요.");

/** 강의평. 강의를 찾아 들어가고, 아래에서 내가 쓴 글을 고친다. */
export default function ReviewsPage() {
  const [query, setQuery] = useState("");
  const [found, setFound] = useState<{ query: string; total: number; pages: number; next: number; rows: ReviewedCourse[] } | null>(null);
  const [mine, setMine] = useState<CourseReview[]>([]);
  const [version, setVersion] = useState(0);
  const [error, setError] = useState(""), [mineError, setMineError] = useState("");
  useEffect(() => {
    let alive = true;
    const timer = setTimeout(() => {
      searchReviewedCourses(query).then(
        ({ content, page }) => { if (alive) { setFound({ query, total: page.totalElements, pages: page.totalPages, next: 1, rows: content }); setError(""); } },
        (err) => { if (alive) setError(messageOf(err)); });
    }, query ? TYPING_MS : 0);
    return () => { alive = false; clearTimeout(timer); };
  }, [query, version]);
  useEffect(() => { getMyCourseReviews().then((rows) => { setMine(rows); setMineError(""); }, (err) => setMineError(messageOf(err))); }, [version]);

  async function more() {
    if (!found) return;
    try {
      const { content } = await searchReviewedCourses(found.query, found.next);
      setFound({ ...found, next: found.next + 1, rows: [...found.rows, ...content] });
    } catch (err) {
      toastError(messageOf(err));
    }
  }
  return (
    <div className={s.page}>
      <BackLink className={`${s.back} hit`} />
      <h1>강의평</h1>
      <p className={s.about}>수업을 들은 학생만 쓸 수 있어요. 누가 썼는지는 보이지 않아요.</p>
      <TextField label="강의 찾기" type="search" placeholder="과목이나 교수 이름" value={query} onChange={(e) => setQuery(e.target.value)} />
      <Link href="/reviews/write" className={`${ui.btn} ${ui.main} ${s.go}`}>강의평 쓰기</Link>
      <Link href="/reviews/evaluation" className={`${ui.btn} ${s.go}`}>학교 강의평가 이어서 하기</Link>
      <p className={s.count} role="status">
        {error ? null : !found ? <><span className={sk.status}>강의평을 불러오고 있어요.</span><Skeleton w="5em" /></> : found.total ? `강의 ${found.total}개` : found.query ? "맞는 강의평을 찾지 못했어요. 다른 말로 찾아보세요." : "들은 수업의 첫 강의평을 남겨 보세요."}
      </p>
      {error ? <SectionFailed message={`강의평을 불러오지 못했어요. ${error}`} onRetry={() => { setError(""); setFound(null); setVersion((n) => n + 1); }} /> : !found ? <CourseRowsSkeleton tail="6em" /> : null}
      <ul className={s.list}>
        {error ? null : found?.rows.map((it) => (
          <li key={`${it.courseNumber}-${it.instructor}`}>
            <Link className={s.course} href={coursePath(it.courseNumber, it.instructor)}>
              <span><b>{it.courseName}</b><small>{it.instructor} 교수님 · 강의평 {it.reviewCount}개</small></span><Stars value={it.averageRating} />
            </Link>
          </li>
        ))}
      </ul>
      {!error && found && found.next < found.pages ? <Button variant="link" onClick={() => void more()}>더 보기</Button> : null}
      {mine.length || mineError ? (
        <section>
          <h2>내가 쓴 강의평</h2>
          {mineError ? <SectionFailed message={`내가 쓴 강의평을 불러오지 못했어요. ${mineError}`} onRetry={() => setVersion((n) => n + 1)} /> : null}
          <ul className={s.list}>{mine.map((it) => <ReviewItem key={it.id} review={it} showCourse onChange={() => setVersion((n) => n + 1)} />)}</ul>
        </section>
      ) : null}
    </div>
  );
}
