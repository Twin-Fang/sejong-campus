import Link from "next/link";
import { useEffect, useState } from "react";
import s from "@/app/(app)/account.module.css";
import { SectionFailed } from "@/components/state/AppStates";
import { getNextCourses, type Graduation, type NextCourses } from "@/lib/api";
import { reasonOf } from "@/lib/community";
import a from "./academic.module.css";

type Group = Graduation["requiredGroups"][number];
const CATEGORY: Record<string, string> = { 공필: "공통교양 필수", 균필: "균형교양 필수", 기필: "학문기초 필수" };
/** 아직 통과하지 못한 인증에서 바로 할 수 있는 일 */
const CERTIFICATION_LINKS: Record<string, { href: string; label: string }> = {
  고전독서: { href: "/classics", label: "시험 예약하기" },
  소프트웨어: { href: "/classics#coding", label: "인증 방법 보기" },
};
/** 서버가 성적이 나온 과목까지만 세어 주는 항목. 나머지는 학교 값 그대로라 지금 듣는 과목이 섞여 있을 수 있다 */
const GRADED_ONLY = ["전공필수", "전공선택", "총학점"];
const count = (group: Group, ...states: string[]) => group.courses.filter((it) => states.includes(it.state)).length;

/** 묶음에서 남은 과목. 다음 학기 강의를 받았으면 열리는 과목을 먼저 보인다 */
function Remaining({ group, next }: { group: Group; next: NextCourses | null }) {
  const left = group.courses.filter((it) => it.state !== "DONE");
  const names = (courses: Group["courses"]) => courses.map((it) => (it.state === "TAKING" ? `${it.name}(듣는 중)` : it.name)).join(", ");
  // 지금 듣는 과목으로 채워지는 묶음은 다음 학기에 들을 것이 없다
  if (!next?.term || count(group, "DONE", "TAKING") >= group.requiredCount) return <small>{names(left)}</small>;
  const offered = left.flatMap((it) => {
    const found = next.courses.find((course) => course.courseNumber === it.courseNumber);
    return found ? [{ ...it, sections: found.sections }] : [];
  });
  const others = left.filter((it) => !offered.some((course) => course.courseNumber === it.courseNumber));
  return (
    <>
      {offered.map(({ courseNumber, name, sections }) => {
        const title = <><strong>{name}</strong><span>{sections.length}개 분반이 열려요</span></>;
        return (
          <div key={courseNumber} className={a.offer}>
            {sections.some((it) => it.schedule || it.instructor) ? (
              <details>
                <summary>{title}</summary>
                <ul>{sections.map((it) => <li key={`${it.section}-${it.department}`}>{it.section}분반 · {it.department} · {it.schedule?.replaceAll(",", ", ") ?? "시간 미정"} · {it.instructor ?? "교수 미정"}</li>)}</ul>
              </details>
            ) : <p>{title}<small>시간과 교수는 아직 정해지지 않았어요.</small></p>}
            <Link href={`/timetable?${new URLSearchParams({ q: name })}`} aria-label={`${name} 시간표에 넣기`}>시간표에 넣기</Link>
          </div>
        );
      })}
      {others.length ? <small>아직 강의 목록에 없어요: {names(others)}</small> : null}
    </>
  );
}

/** 졸업까지 남은 것. 학교의 졸업요건자가진단 결과라 참고용이라는 안내를 꼭 함께 보인다. */
export function GraduationProgress({ graduation }: { graduation: Graduation | null }) {
  const [next, setNext] = useState<NextCourses | null>(null);
  const [failed, setFailed] = useState(""), [tries, setTries] = useState(0);
  useEffect(() => {
    if (!graduation) return;
    let alive = true;
    getNextCourses().then((value) => { if (alive) { setNext(value); setFailed(""); } }, (err) => { if (alive) setFailed(reasonOf(err)); });
    return () => { alive = false; };
  }, [graduation, tries]);
  if (!graduation) {
    return (
      <>
        <h2 className={a.title}>졸업까지 남은 것</h2>
        <p className={s.none}>졸업 요건은 아직 받지 못했어요. 다시 로그인하면 학교에서 받아 와요.</p>
      </>
    );
  }
  const { credits, certifications, requiredGroups } = graduation;
  const unsure = credits.map((it) => it.name).filter((name) => !GRADED_ONLY.includes(name));
  const unmet = requiredGroups.filter((group) => count(group, "DONE") < group.requiredCount);
  return (
    <>
      <h2 className={a.title}>졸업까지 남은 것</h2>
      <p className={a.caution}>학교의 졸업요건자가진단 결과예요. 참고용이라 실제 졸업 심사와 다를 수 있어요. 학점에는 성적이 나온 과목만 들어 있어요.{unsure.length ? ` ${unsure.join(", ")} 학점에는 지금 듣는 과목도 들어 있을 수 있어요.` : ""}</p>
      <ul className={a.credits}>
        {credits.map((it) => (
          <li key={it.name}>
            <b>{it.name}</b>
            <span>{it.earned} / {it.required}학점</span>
            <i aria-hidden="true"><i style={{ width: `${Math.min(100, (it.earned / it.required) * 100)}%` }} /></i>
            <strong data-done={it.lacking <= 0 || undefined}>{it.lacking > 0 ? `${it.lacking}학점 남았어요` : "다 채웠어요"}</strong>
          </li>
        ))}
      </ul>
      {certifications.length ? (
        <>
          <h3 className={a.subtitle}>졸업 인증</h3>
          <ul className={a.rows}>{certifications.map((it) => {
            const to = it.status === "합격" ? undefined : CERTIFICATION_LINKS[it.name];
            return <li key={it.name}><span>{it.name}{to ? <Link href={to.href}>{to.label}</Link> : null}</span><b data-done={it.status === "합격" || undefined}>{it.status}</b></li>;
          })}</ul>
        </>
      ) : null}
      {requiredGroups.length ? (
        <>
          <h3 className={a.subtitle}>필수 과목</h3>
          <p className={s.none}>{unmet.length ? `${requiredGroups.length}개 묶음 가운데 ${unmet.length}개가 남았어요.` : "필수 과목을 모두 들었어요."} 다른 과목으로 대신 인정받은 것은 빠져 있을 수 있어요.</p>
          {unmet.length && next?.term ? <p className={s.none}>{next.term.year}년 {next.term.name}에 열리는 강의를 함께 보여 드려요. 강의 목록은 바뀔 수 있어요.</p> : null}
          {unmet.length && next && !next.term ? <p className={s.none}>다음 학기 강의를 볼 수 있게 되면 여기에 함께 보여 드려요.</p> : null}
          {unmet.length && failed ? <SectionFailed message={`다음 학기 강의를 불러오지 못했어요. ${failed}`} onRetry={() => { setFailed(""); setTries((n) => n + 1); }} /> : null}
          <ul className={a.groups}>
            {unmet.map((group) => {
              const need = group.requiredCount - count(group, "DONE");
              const left = count(group, "TAKING", "NOT_TAKEN");
              return (
                <li key={group.courses[0].courseNumber}>
                  <b>{CATEGORY[group.category] ?? group.category} <span>{left > need ? `아래에서 ${need}과목만 더 들으면 돼요` : `${need}과목 더 필요해요`}{count(group, "TAKING") >= need ? " · 지금 듣고 있어요" : ""}</span></b>
                  <Remaining group={group} next={next} />
                </li>
              );
            })}
          </ul>
        </>
      ) : null}
    </>
  );
}
