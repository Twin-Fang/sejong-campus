import s from "@/app/(app)/account.module.css";
import type { Graduation } from "@/lib/api";
import a from "./academic.module.css";

type Group = Graduation["requiredGroups"][number];
const CATEGORY: Record<string, string> = { 공필: "공통교양 필수", 균필: "균형교양 필수", 기필: "학문기초 필수" };
const count = (group: Group, ...states: string[]) => group.courses.filter((it) => states.includes(it.state)).length;

/** 졸업까지 남은 것. 학교의 졸업요건자가진단 결과라 참고용이라는 안내를 꼭 함께 보인다. */
export function GraduationProgress({ graduation }: { graduation: Graduation | null }) {
  if (!graduation) {
    return (
      <>
        <h2 className={a.title}>졸업까지 남은 것</h2>
        <p className={s.none}>졸업 요건은 아직 받지 못했어요. 다시 로그인하면 학교에서 받아 와요.</p>
      </>
    );
  }
  const { credits, certifications, requiredGroups } = graduation;
  const unmet = requiredGroups.filter((group) => count(group, "DONE") < group.requiredCount);
  return (
    <>
      <h2 className={a.title}>졸업까지 남은 것</h2>
      <p className={a.caution}>학교의 졸업요건자가진단 결과예요. 참고용이라 실제 졸업 심사와 다를 수 있어요. 학점에는 지금 듣는 과목도 들어 있어요.</p>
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
          <ul className={a.rows}>{certifications.map((it) => <li key={it.name}><span>{it.name}</span><b data-done={it.status === "합격" || undefined}>{it.status}</b></li>)}</ul>
        </>
      ) : null}
      {requiredGroups.length ? (
        <>
          <h3 className={a.subtitle}>필수 과목</h3>
          <p className={s.none}>{unmet.length ? `${requiredGroups.length}개 묶음 가운데 ${unmet.length}개가 남았어요.` : "필수 과목을 모두 들었어요."} 다른 과목으로 대신 인정받은 것은 빠져 있을 수 있어요.</p>
          <ul className={a.groups}>
            {unmet.map((group) => {
              const need = group.requiredCount - count(group, "DONE");
              const left = count(group, "TAKING", "NOT_TAKEN");
              return (
                <li key={group.courses[0].courseNumber}>
                  <b>{CATEGORY[group.category] ?? group.category} <span>{left > need ? `아래에서 ${need}과목만 더 들으면 돼요` : `${need}과목 더 필요해요`}{count(group, "TAKING") >= need ? " · 지금 듣고 있어요" : ""}</span></b>
                  <small>{group.courses.filter((it) => it.state !== "DONE").map((it) => (it.state === "TAKING" ? `${it.name}(듣는 중)` : it.name)).join(", ")}</small>
                </li>
              );
            })}
          </ul>
        </>
      ) : null}
    </>
  );
}
