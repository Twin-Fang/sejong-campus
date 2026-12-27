"use client";

import Link from "next/link";
import { useState } from "react";
import s from "@/app/(app)/account.module.css";
import { Button } from "@/components/Button";
import { SchoolConnect } from "@/components/classroom/SchoolConnect";
import { useSchool } from "@/components/classroom/useSchool";
import { Skeleton } from "@/components/Skeleton";
import { SectionFailed } from "@/components/state/AppStates";
import ui from "@/components/ui.module.css";
import { getCurrentGrades, type CurrentGrades as Grades } from "@/lib/api";
import a from "./academic.module.css";
import f from "./finance.module.css";

const HIDDEN = { NOT_POSTED: "교수님이 아직 공개하지 않았어요", EVALUATION_REQUIRED: "강의평가와 강의의견을 내면 볼 수 있어요" };
const day = (date: string) => { const [, month, date_] = date.split("-").map(Number); return `${month}월 ${date_}일`; };

/** 이번 학기 과목의 등급과 점수. 저장하지 않아서 열 때마다 학교에서 받고, 학교가 정한 조회 기간에만 보인다. */
export function CurrentGrades() {
  const { data, error, disconnected, loading, reload } = useSchool(getCurrentGrades, "current-grades");
  const [connecting, setConnecting] = useState(false);
  return (
    <>
      <h3 className={a.subtitle}>{data?.term ? `${data.term.year}년 ${data.term.name} 성적` : "이번 학기 성적"}</h3>
      {disconnected ? (connecting ? <SchoolConnect inline onConnected={reload} /> : (
        <>
          <p className={s.none}>학교와 연결이 끊겼어요. 비밀번호를 넣으면 과목마다 점수를 볼 수 있어요.</p>
          <p className={f.retry}><Button onClick={() => setConnecting(true)}>이번 학기 성적 보기</Button></p>
        </>
      ))
        : loading ? <div className={f.waiting} role="status" aria-label="학교에서 받고 있어요"><Skeleton h="48px" /><Skeleton h="48px" /></div>
        : !data ? <SectionFailed message={error} onRetry={reload} />
        : !data.open ? <p className={s.none}>학교가 성적 조회 기간을 열면 여기에 보여요.</p>
        : data.courses.length ? (
          <>
            {data.countedCourses ? (
              <dl className={s.nums}>
                <div><dt>학기 평균 평점</dt><dd>{data.averageGrade?.toFixed(2) ?? "–"}</dd></div>
                <div><dt>취득 학점</dt><dd>{data.earnedCredits}</dd></div>
              </dl>
            ) : null}
            {data.countedCourses && data.countedCourses < data.courses.length ? <p className={s.none}>{data.courses.length}과목 중 {data.countedCourses}과목 기준이에요.</p> : null}
            {data.courses.map((it) => <Course key={it.courseNumber} course={it} />)}
            {data.courses.some((it) => it.state === "EVALUATION_REQUIRED") ? <p className={f.retry}><Link href="/reviews/evaluation" className={ui.btn}>강의평가 하러 가기</Link></p> : null}
            <p className={f.note}>{data.to ? `${day(data.to)}까지 볼 수 있어요. ` : ""}성적은 확정되기 전에 바뀔 수 있어요.</p>
          </>
        ) : <p className={s.none}>이번 학기에 듣는 강의가 없어요.</p>}
    </>
  );
}

function Course({ course }: { course: Grades["courses"][number] }) {
  const about = `${course.category} · ${course.credits}학점`;
  if (course.state !== "POSTED") {
    return <div className={f.term}><div className={f.course}><span>{course.name}<small>{HIDDEN[course.state]}</small></span><strong aria-hidden="true">–</strong></div></div>;
  }
  return (
    <details className={f.term}>
      <summary className={f.course}><span>{course.name}<small>{about}{course.score === null ? "" : ` · 총점 ${course.score}점`}</small></span><strong>{course.grade}</strong></summary>
      <ul className={f.items}>
        {course.items.map((it) => (
          <li key={it.name}><span>{it.name}<small>{it.weight}% 반영</small></span><b>{it.score === null ? "–" : `${it.score}점`}</b><i><i style={{ width: `${Math.min(100, it.score ?? 0)}%` }} /></i></li>
        ))}
      </ul>
    </details>
  );
}
