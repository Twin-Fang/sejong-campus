"use client";

import Link from "next/link";
import h from "@/app/(app)/home.module.css";
import { aboutTask, COURSES, groupTasks, isUrgent, loadDeadlines, stateLabel, titleOf } from "@/lib/ecampus";
import { useLoad } from "@/lib/useLoad";
import { clock, isToday } from "@/lib/when";

const FIRST = 4;

/** 과목 마감: 집현캠퍼스를 연결한 학생의 과제와 영상. 마감이 없거나 받지 못했으면 구역을 두지 않는다. 받지 못한 까닭은 내 과목에서 보인다 */
export function CourseDeadlines() {
  const groups = groupTasks(useLoad(loadDeadlines).value ?? []).slice(0, FIRST);
  if (!groups.length) return null;
  return (
    <section className={h.sec} id="courses">
      <h2>과목 마감<Link href={COURSES}>내 과목 보기</Link></h2>
      <div className={h.cols}>
        <div>
          <h3>가까운 것부터</h3>
          {groups.map((group, i) => {
            const [first] = group, today = first.endsAt && isToday(first.endsAt);
            return (
              <Link key={first.id} href={`${COURSES}/${first.courseId}`} className={h.row}>
                <b style={isUrgent(first) ? undefined : { color: "inherit" }}>{i === 0 && today ? "오늘" : stateLabel(first)}{today ? <small>{clock(first.endsAt!)}까지</small> : null}</b>
                <span>{titleOf(group)}<small>{aboutTask(first)}</small></span>
              </Link>
            );
          })}
        </div>
      </div>
    </section>
  );
}
