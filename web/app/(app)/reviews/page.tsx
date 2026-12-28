"use client";

import Link from "next/link";
import { useEffect, useState } from "react";
import { Icon } from "@/components/Icon";
import s from "@/components/review/review.module.css";
import c from "@/components/review/courseReview.module.css";
import { RecentReview } from "@/components/review/RecentReview";
import { ReviewItem } from "@/components/review/ReviewItem";
import { ReviewTop } from "@/components/review/ReviewTop";
import { CourseRowsSkeleton } from "@/components/review/ReviewSkeleton";
import { Stars } from "@/components/review/Stars";
import { SectionFailed } from "@/components/state/AppStates";
import ui from "@/components/ui.module.css";
import { getMyCourseReviews, getRecentCourseReviews, getWritableCourses, searchReviewedCourses, type CourseReview, type ReviewedCourse } from "@/lib/api";
import { reasonOf } from "@/lib/community";
import { coursePath } from "@/lib/courseReview";
import { toastError } from "@/lib/toast";
import { useLoad } from "@/lib/useLoad";

const TYPING_MS = 300, FEW = 6;

/** 과목이나 교수 이름으로 찾은 강의. 검색어가 바뀌면 key로 새로 그린다. */
function Found({ query }: { query: string }) {
  const [found, setFound] = useState<{ total: number; pages: number; next: number; rows: ReviewedCourse[] } | null>(null);
  const [error, setError] = useState(""), [version, setVersion] = useState(0);
  useEffect(() => {
    let alive = true;
    const timer = setTimeout(() => {
      searchReviewedCourses(query).then(
        ({ content, page }) => { if (alive) { setFound({ total: page.totalElements, pages: page.totalPages, next: 1, rows: content }); setError(""); } },
        (err) => { if (alive) setError(reasonOf(err)); });
    }, TYPING_MS);
    return () => { alive = false; clearTimeout(timer); };
  }, [query, version]);
  async function more() {
    if (!found) return;
    try {
      const { content } = await searchReviewedCourses(query, found.next);
      setFound({ ...found, next: found.next + 1, rows: [...found.rows, ...content] });
    } catch (err) {
      toastError(reasonOf(err));
    }
  }
  if (error) return <SectionFailed message={`강의평을 불러오지 못했어요. ${error}`} onRetry={() => { setError(""); setVersion((n) => n + 1); }} />;
  return (
    <>
      <p className={s.count} role="status">{!found ? "찾고 있어요" : found.total ? `강의 ${found.total}개` : "맞는 강의평을 찾지 못했어요. 다른 말로 찾아보세요."}</p>
      {found ? (
        <ul className={s.list}>
          {found.rows.map((it) => (
            <li key={`${it.courseNumber}-${it.instructor}`}>
              <Link className={s.course} href={coursePath(it.courseNumber, it.instructor)}>
                <span><b>{it.courseName}</b><small>{it.instructor} 교수님 · 강의평 {it.reviewCount}개</small></span><Stars value={it.averageRating} />
              </Link>
            </li>
          ))}
        </ul>
      ) : <CourseRowsSkeleton tail="6em" />}
      {found && found.next < found.pages ? <button type="button" className={c.more} onClick={() => void more()}>강의 더 보기</button> : null}
    </>
  );
}

/** 들은 과목. 쓰지 않은 과목을 누르면 쓰기로, 쓴 과목을 누르면 그 강의의 강의평으로 간다. */
function Taken({ mine }: { mine: CourseReview[] }) {
  const { value, error, retry } = useLoad(getWritableCourses), [all, setAll] = useState(false);
  if (error) return <SectionFailed message={`들은 과목을 불러오지 못했어요. ${error}`} onRetry={retry} />;
  if (!value) return null;
  if (!value.received) {
    return <section><h2>내 강의</h2><p className={s.about}>학교에서 성적과 시간표를 받으면 들은 과목에 강의평을 쓸 수 있어요.</p><Link href="/me#grades" className={`${ui.btn} ${c.school}`}>성적과 시간표 받기</Link></section>;
  }
  const next = value.courses.find((it) => !it.reviewed), writePath = (course: string) => `/reviews/write?course=${encodeURIComponent(course)}`;
  return (
    <>
      {value.courses.length ? (
        <section>
          <h2>내 강의</h2>
          <ul className={c.mine}>
            {value.courses.slice(0, all ? undefined : FEW).map((it) => {
              const written = mine.find((review) => review.courseNumber === it.courseNumber);
              return <li key={it.courseNumber}><Link href={written ? coursePath(written.courseNumber, written.instructor) : writePath(it.courseNumber)}><i><Icon name="book" size={20} /></i><span><strong>{it.name}</strong>{it.termName}</span><small>{it.reviewed ? "이미 썼어요" : "강의평 쓰기"}</small></Link></li>;
            })}
          </ul>
          {!all && value.courses.length > FEW ? <button type="button" className={c.more} onClick={() => setAll(true)}>내 강의 더 보기</button> : null}
        </section>
      ) : null}
      {next ? <Link className={c.ask} href={writePath(next.courseNumber)}><i><Icon name="pen" /></i><span>{next.termName}에 들은<br /><strong>{next.name}</strong> 수업은 어땠어요?<br />다른 학생에게 알려 주세요.<b>강의평 쓰기</b></span></Link> : null}
    </>
  );
}

const loadRecent = () => getRecentCourseReviews(0);

function Recent() {
  const { value, error, retry } = useLoad(loadRecent);
  const [added, setAdded] = useState<CourseReview[]>([]), [pages, setPages] = useState(1);
  if (error) return <section><h2>최근 강의평</h2><SectionFailed message={`최근 강의평을 불러오지 못했어요. ${error}`} onRetry={retry} /></section>;
  if (!value) return <section><h2>최근 강의평</h2><CourseRowsSkeleton lines={2} /></section>;
  async function more() {
    try {
      const { content } = await getRecentCourseReviews(pages);
      setAdded([...added, ...content]);
      setPages(pages + 1);
    } catch (err) {
      toastError(reasonOf(err));
    }
  }
  // 보는 동안 새 글이 올라오면 앞의 글이 다음 쪽에 한 번 더 온다
  const rows = [...new Map([...value.content, ...added].map((it) => [it.id, it])).values()];
  return (
    <section>
      <h2>최근 강의평</h2>
      {rows.length ? <ul className={c.reviews}>{rows.map((it) => <RecentReview key={it.id} review={it} />)}</ul> : <p className={s.count}>들은 수업의 첫 강의평을 남겨 보세요.</p>}
      {pages < value.page.totalPages ? <button type="button" className={c.more} onClick={() => void more()}>강의평 더 보기</button> : null}
    </section>
  );
}

/** 강의평. 찾기, 내 강의, 최근 강의평, 내가 쓴 강의평 순서다. 찾는 동안에는 찾은 강의만 보인다. */
export default function ReviewsPage() {
  const [query, setQuery] = useState(""), [version, setVersion] = useState(0);
  const [mine, setMine] = useState<CourseReview[]>([]), [mineError, setMineError] = useState("");
  useEffect(() => { getMyCourseReviews().then((rows) => { setMine(rows); setMineError(""); }, (err) => setMineError(reasonOf(err))); }, [version]);
  const typed = query.trim();
  return (
    <div className={`${s.page} ${c.home}`}>
      <ReviewTop>강의평</ReviewTop>
      <label className={c.search}><input type="search" aria-label="강의 찾기" placeholder="과목이나 교수 이름" value={query} onChange={(e) => setQuery(e.target.value)} /><Icon name="search" size={22} /></label>
      {typed ? <Found key={typed} query={typed} /> : (
        <>
          <Taken key={version} mine={mine} />
          <Link href="/reviews/evaluation" className={`${ui.btn} ${c.school}`}>학교 강의평가 이어서 하기</Link>
          <Recent key={`recent${version}`} />
          {mine.length || mineError ? (
            <section>
              <h2>내가 쓴 강의평</h2>
              {mineError ? <SectionFailed message={`내가 쓴 강의평을 불러오지 못했어요. ${mineError}`} onRetry={() => setVersion((n) => n + 1)} /> : null}
              <ul className={c.reviews}>{mine.map((it) => <ReviewItem key={it.id} review={it} showCourse onChange={() => setVersion((n) => n + 1)} />)}</ul>
            </section>
          ) : null}
        </>
      )}
    </div>
  );
}
