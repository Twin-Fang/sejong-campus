"use client";

import Link from "next/link";
import { useEffect, useState } from "react";
import { Button } from "@/components/Button";
import { Icon } from "@/components/Icon";
import { SectionFailed } from "@/components/state/AppStates";
import { TextField } from "@/components/TextField";
import { ApiError, searchLectures, type Lecture, type ReviewedCourse, type Term } from "@/lib/api";
import { coursePath } from "@/lib/courseReview";
import { conflictOf, timeText } from "@/lib/timetable";
import s from "./timetable.module.css";

const TYPING_MS = 300, LECTURE_LIMIT = 300, COURSE_STEP = 8;

const groupByCourse = (lectures: Lecture[]) => [...Map.groupBy(lectures, (it) => it.courseNumber).values()];

type Props = { term: Term; asked: string; chosen: Lecture[]; busy: boolean; open: boolean; onClose: () => void; onPreview: (lecture: Lecture | null) => void; onAdd: (lecture: Lecture) => void; onDrop: (lecture: Lecture) => void };

/** 개설 강의 찾기. 분반은 과목으로 묶어 접어 둔다. 좁은 화면에서는 아래에서 올라오는 창이고 넓은 화면에서는 시간표 옆에 있다. */
export function LectureSearch({ term, asked, chosen, busy, open, onClose, onPreview, onAdd, onDrop }: Props) {
  const [query, setQuery] = useState(asked);
  const [found, setFound] = useState<{ query: string; total: number; lectures: Lecture[]; reviews: ReviewedCourse[] } | null>(null);
  const [error, setError] = useState("");
  const [onlyFree, setOnlyFree] = useState(false);
  const [category, setCategory] = useState("");
  const [opened, setOpened] = useState("");
  const [tries, setTries] = useState(0);
  const [shownCount, setShownCount] = useState(COURSE_STEP);
  useEffect(() => {
    let alive = true;
    const timer = setTimeout(() => {
      searchLectures(term, query, LECTURE_LIMIT).then(
        (result) => {
          if (!alive) return;
          setFound({ query, ...result });
          setError("");
          setCategory("");
          setShownCount(COURSE_STEP);
        },
        (err) => { if (alive) setError(err instanceof ApiError ? err.message : "지금은 강의를 찾지 못했어요. 잠시 뒤 다시 시도해 주세요."); });
    }, query ? TYPING_MS : 0);
    return () => { alive = false; clearTimeout(timer); };
  }, [term, query, tries]);

  const lectures = found?.lectures ?? [];
  const categories = [...new Set(lectures.map((it) => it.category))];
  const has = (lecture: Lecture) => chosen.some((it) => it.key === lecture.key);
  const matched = lectures.filter((it) => (!category || it.category === category) && (!onlyFree || has(it) || !conflictOf(it, chosen)));
  const courses = groupByCourse(matched);
  // 다음 학기는 시간이 나중에 올라와서 대부분 비어 있을 수 있다
  const isMostlyUnscheduled = lectures.filter((it) => !it.slots.length).length > lectures.length / 2;
  const status = !found ? "강의를 불러오고 있어요."
    : !courses.length ? "맞는 강의를 찾지 못했어요. 다른 말로 찾거나 고른 조건을 풀어 보세요."
      : `${found.query ? "" : "내 학과의 "}과목 ${courses.length}개, 분반 ${matched.length}개${found.total > lectures.length ? "예요. 더 자세히 적으면 좁혀져요." : ""}`;

  return (
    <section className={s.search} data-open={open || undefined} aria-label="강의 찾기" onKeyDown={(e) => { if (e.key === "Escape") onClose(); }}>
      <div className={s.searchTools}>
        <p className={s.finderHead}><b>강의 찾기</b><Button variant="link" onClick={onClose}>접기</Button></p>
        <TextField label="과목, 교수, 학과 이름이나 학수번호" type="search" value={query} onChange={(e) => setQuery(e.target.value)} />
        <p className={s.filters} role="group" aria-label="강의 거르기">
          <button type="button" aria-pressed={onlyFree} onClick={() => setOnlyFree(!onlyFree)}>넣을 수 있는 강의만</button>
          {categories.length > 1 ? categories.map((it) => <button key={it} type="button" aria-pressed={it === category} onClick={() => setCategory(it === category ? "" : it)}>{it}</button>) : null}
        </p>
      </div>
      <div className={s.results}>
        {error ? <SectionFailed message={error} onRetry={() => { setError(""); setTries((n) => n + 1); }} /> : <p className={s.count} role="status">{status}</p>}
        {!error && isMostlyUnscheduled ? <p className={s.warn}>아직 시간이 정해지지 않은 강의가 많아요. 시간이 없으면 겹치는지 확인할 수 없어요.</p> : null}
        <ul className={s.courses}>
          {(error ? [] : courses).slice(0, shownCount).map((sections) => {
            const course = sections[0], isOpen = opened === course.courseNumber, mine = sections.find(has);
            const isBlocked = !mine && sections.every((it) => conflictOf(it, chosen));
            const hasManyDepartments = sections.some((it) => it.department !== course.department);
            return (
              <li key={course.courseNumber}>
                <button type="button" className={s.course} aria-expanded={isOpen} onClick={() => { setOpened(isOpen ? "" : course.courseNumber); onPreview(null); }}>
                  <span><b>{course.name}</b><small>{course.courseNumber} · {course.category} · {course.credits}학점</small></span>
                  <small data-mine={!!mine || undefined}>{mine ? `${mine.section}분반 넣었어요` : isBlocked ? "넣은 강의와 겹쳐요" : `분반 ${sections.length}개`}</small>
                  <Icon name="down" />
                </button>
                {isOpen ? (
                  // 손가락을 떼도 leave가 오므로 마우스일 때만 지운다
                  <ul className={s.sections} onPointerLeave={(e) => { if (e.pointerType === "mouse") onPreview(null); }}>
                    {sections.map((it) => {
                      const isMine = has(it), conflict = isMine ? null : conflictOf(it, chosen);
                      const review = found?.reviews.find((row) => row.courseNumber === it.courseNumber && row.instructor === it.instructor);
                      return (
                        <li key={it.key} data-blocked={!!conflict || undefined} onPointerEnter={() => onPreview(isMine || conflict ? null : it)}>
                          <span>
                            <b>{it.section}분반</b> {timeText(it.slots)}
                            <small>{[it.instructor || "교수 미정", it.room, hasManyDepartments ? it.department : ""].filter(Boolean).join(" · ")}</small>
                            {review ? <Link className={s.review} href={coursePath(it.courseNumber, it.instructor)}>★ {review.averageRating.toFixed(1)} · 강의평 {review.reviewCount}개</Link> : null}
                            {conflict ? <em>{conflict}</em> : null}
                          </span>
                          {isMine ? <Button disabled={busy} onClick={() => onDrop(it)} aria-label={`${it.name} ${it.section}분반 빼기`}>빼기</Button>
                            : conflict ? null : <Button variant="danger" disabled={busy} onFocus={() => onPreview(it)} onBlur={() => onPreview(null)} onClick={() => onAdd(it)} aria-label={`${it.name} ${it.section}분반 넣기`}>넣기</Button>}
                        </li>
                      );
                    })}
                  </ul>
                ) : null}
              </li>
            );
          })}
        </ul>
        {!error && courses.length > shownCount ? <Button className={s.wide} onClick={() => setShownCount(shownCount + COURSE_STEP * 2)}>과목 더 보기</Button> : null}
      </div>
    </section>
  );
}
