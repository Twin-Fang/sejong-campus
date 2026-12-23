"use client";

import Link from "next/link";
import { useEffect, useRef, useState } from "react";
import { Button } from "@/components/Button";
import { TextField } from "@/components/TextField";
import { ApiError, searchLectures, type Lecture, type ReviewedCourse, type Term } from "@/lib/api";
import { coursePath } from "@/lib/courseReview";
import { conflictOf } from "@/lib/timetable";
import s from "./timetable.module.css";

const TYPING_MS = 300;

// 월수 09:00~10:30처럼 시간이 같은 요일을 묶는다
function timeText(slots: Lecture["slots"]): string {
  const days = new Map<string, string>();
  for (const { day, start, end } of slots) days.set(`${start}~${end}`, (days.get(`${start}~${end}`) ?? "") + day);
  return [...days].map(([time, day]) => `${day} ${time}`).join(", ") || "시간 미정";
}

/** 개설 강의 찾기. 찾는 말이 없으면 내 학과의 강의를 보여 준다. 함께 들을 수 없는 강의는 넣는 대신 이유를 적는다. */
export function LectureSearch({ term, asked, chosen, busy, onAdd, onDrop }: { term: Term; asked: string; chosen: Lecture[]; busy: boolean; onAdd: (lecture: Lecture) => void; onDrop: (lecture: Lecture) => void }) {
  const [query, setQuery] = useState(asked);
  const top = useRef<HTMLElement>(null);
  // 휴대폰에서는 강의 찾기가 시간표 아래에 있어, 찾을 과목을 들고 왔으면 거기로 옮긴다
  useEffect(() => { if (asked) top.current?.scrollIntoView(); }, [asked]);
  const [found, setFound] = useState<{ query: string; total: number; lectures: Lecture[]; reviews: ReviewedCourse[] } | null>(null);
  const [error, setError] = useState("");
  useEffect(() => {
    let alive = true;
    const timer = setTimeout(() => {
      searchLectures(term, query).then(
        (result) => { if (alive) { setFound({ query, ...result }); setError(""); } },
        (err) => { if (alive) setError(err instanceof ApiError ? err.message : "지금은 강의를 찾지 못했어요. 잠시 뒤 다시 시도해 주세요."); });
    }, query ? TYPING_MS : 0);
    return () => { alive = false; clearTimeout(timer); };
  }, [term, query]);
  // 다음 학기는 시간이 나중에 올라와서 대부분 비어 있을 수 있다
  const mostlyUnscheduled = !!found?.lectures.length && found.lectures.filter((it) => !it.slots.length).length > found.lectures.length / 2;
  return (
    <section ref={top} className={s.search} aria-label="개설 강의">
      <TextField label="강의 찾기" type="search" placeholder="과목, 교수, 학과 이름" value={query} onChange={(e) => setQuery(e.target.value)} />
      <p className={s.count} role="status">
        {error || (!found ? "강의를 불러오고 있어요." : found.total === 0 ? "맞는 강의를 찾지 못했어요. 다른 말로 찾아보세요."
          : `${found.query ? "" : "내 학과의 "}강의 ${found.total}개${found.total > found.lectures.length ? ` 가운데 ${found.lectures.length}개예요. 더 자세히 적으면 좁혀져요.` : ""}`)}
      </p>
      {mostlyUnscheduled ? <p className={s.warn}>아직 시간이 정해지지 않은 강의가 많아요. 시간이 없으면 겹치는지 확인할 수 없어요.</p> : null}
      <ul className={s.list}>
        {found?.lectures.map((it) => {
          const has = chosen.some((row) => row.key === it.key), conflict = has ? null : conflictOf(it, chosen);
          const review = found.reviews.find((row) => row.courseNumber === it.courseNumber && row.instructor === it.instructor);
          return (
            <li key={it.key}>
              <span>
                <b>{it.name}</b>
                <small>{timeText(it.slots)}{it.room ? ` · ${it.room}` : ""}</small>
                <small>{it.category} · {it.credits}학점 · {it.section}분반 · {it.instructor || "교수 미정"} · {it.department}</small>
                {review ? <Link className={s.review} href={coursePath(it.courseNumber, it.instructor)}>★ {review.averageRating.toFixed(1)} · 강의평 {review.reviewCount}개</Link> : null}
                {conflict ? <em>{conflict}</em> : null}
              </span>
              {has ? <Button disabled={busy} onClick={() => onDrop(it)} aria-label={`${it.name} ${it.section}분반 빼기`}>빼기</Button>
                : conflict ? null : <Button disabled={busy} onClick={() => onAdd(it)} aria-label={`${it.name} ${it.section}분반 넣기`}>넣기</Button>}
            </li>
          );
        })}
      </ul>
    </section>
  );
}
