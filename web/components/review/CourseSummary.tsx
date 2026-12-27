"use client";

import { useCallback } from "react";
import { Icon } from "@/components/Icon";
import { SectionFailed } from "@/components/state/AppStates";
import { getCourseReviewSummary } from "@/lib/api";
import { ATTENDANCES, EXAMS, GRADINGS, TEAMWORKS, WORKLOADS } from "@/lib/courseReview";
import { useLoad } from "@/lib/useLoad";
import { StarRow } from "./StarRow";
import s from "./courseReview.module.css";

type Row = { label: string; count: number; percent: number; top: boolean };

/** 비율의 분모는 그 항목을 고른 사람 수다. 아무도 고르지 않았으면 빈 목록이다. */
function rowsOf<K extends string>(options: [K, string][], counts: Record<K, number>): Row[] {
  const total = options.reduce((sum, [key]) => sum + counts[key], 0), most = Math.max(...options.map(([key]) => counts[key]));
  return total ? options.map(([key, label]) => ({ label, count: counts[key], percent: Math.round(counts[key] / total * 100), top: counts[key] === most })) : [];
}

function Bars({ title, rows }: { title: string; rows: Row[] }) {
  return rows.length ? <div className={s.bars}><dt>{title}</dt>{rows.map((it) => <dd key={it.label} data-top={it.top ? "" : undefined}><span><i style={{ width: `${it.percent}%` }} />{it.label}</span><b>{it.percent}%</b></dd>)}</div> : null;
}

/** 고른 사람이 있는 것만 많은 순서로 늘어놓고, 가장 많은 것에 표시한다. */
function Picks({ title, rows }: { title: string; rows: Row[] }) {
  return rows.length ? <div className={s.picks}><dt>{title}</dt><dd>{rows.filter((it) => it.count).sort((a, b) => b.count - a.count).map((it) => <span key={it.label} data-top={it.top ? "" : undefined}>{it.label}{it.top ? <Icon name="check" size={13} /> : null}</span>)}</dd></div> : null;
}

/** 과목 화면 맨 위의 요약: 평균, 점수별 비율, 과제, 조모임, 성적, 출결, 시험. 강의평이 없으면 그리지 않는다. */
export function CourseSummary({ course, instructor }: { course: string; instructor: string }) {
  const { value, error, retry } = useLoad(useCallback(() => getCourseReviewSummary(course, instructor), [course, instructor]));
  if (error) return <SectionFailed message={`강의평 요약을 불러오지 못했어요. ${error}`} onRetry={retry} />;
  if (!value?.reviewCount) return null;
  const scores = ([5, 4, 3, 2, 1] as const).map((score) => ({ score, count: value.ratings[score] }));
  // 서버의 평균은 소수 첫째 자리까지라 점수별 수로 다시 센다
  const average = scores.reduce((sum, it) => sum + it.score * it.count, 0) / value.reviewCount;
  return (
    <section className={s.summary} aria-label="강의평 요약">
      <p className={s.average}><b>{average.toFixed(2)}</b><StarRow value={average} size={20} /><span>({value.reviewCount}개)</span></p>
      <ul>
        {scores.map(({ score, count }) => {
          const percent = Math.round(count / value.reviewCount * 100);
          return <li key={score} data-on={count ? "" : undefined}><span><Icon name="star" size={12} />{score}<span className={s.hide}>점</span></span><i><i style={{ width: `${percent}%` }} /></i><b>{percent}%</b></li>;
        })}
      </ul>
      <dl>
        <Bars title="과제" rows={rowsOf(WORKLOADS, value.workload)} />
        <Bars title="조모임" rows={rowsOf(TEAMWORKS, value.teamwork)} />
        <Bars title="성적" rows={rowsOf(GRADINGS, value.grading)} />
        <Picks title="출결" rows={rowsOf(ATTENDANCES, value.attendance)} />
        <Picks title="시험" rows={rowsOf(EXAMS, value.exam)} />
      </dl>
    </section>
  );
}
