import Link from "next/link";
import { useCallback } from "react";
import h from "@/components/community/home/home.module.css";
import { Icon } from "@/components/Icon";
import { Related } from "@/components/Related";
import { getExams, searchReviewedCourses } from "@/lib/api";
import { coursePath } from "@/lib/courseReview";
import { useLoad } from "@/lib/useLoad";
import { Stars } from "./Stars";

const MAX = 2;

async function load(course: string, instructor: string) {
  // 한쪽을 받지 못해도 다른 쪽은 보인다
  const [others, exams] = await Promise.all([
    searchReviewedCourses(course).then(({ content }) => content.filter((it) => it.courseNumber === course && it.instructor !== instructor).sort((a, b) => b.reviewCount - a.reviewCount).slice(0, MAX), () => []),
    getExams("ON_SALE", course, null, 0).then(({ page }) => page.totalElements, () => 0),
  ]);
  return { others, exams };
}

/** 강의평 끝에서 같은 과목의 다른 교수와 족보로 이어 준다. */
export function NextCourses({ course, instructor }: { course: string; instructor: string }) {
  const { value } = useLoad(useCallback(() => load(course, instructor), [course, instructor]));
  if (!value || (!value.others.length && !value.exams)) return null;
  return (
    <Related title="이 과목을 더 알아보세요">
      <ul className={h.rows}>
        {value.others.map((it) => (
          <li key={it.instructor}><Link href={coursePath(course, it.instructor)}><span><strong>{it.instructor} 교수님</strong><small>같은 과목 · 강의평 {it.reviewCount}개</small></span><Stars value={it.averageRating} /></Link></li>
        ))}
        {value.exams ? <li><Link href={`/exams?q=${encodeURIComponent(course)}`}><span><strong>이 과목 족보</strong><small>{value.exams}건</small></span><Icon name="next" size={20} /></Link></li> : null}
      </ul>
    </Related>
  );
}
