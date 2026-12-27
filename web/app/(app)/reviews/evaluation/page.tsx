"use client";

import { useState } from "react";
import { BackLink } from "@/components/BackLink";
import { Button } from "@/components/Button";
import { SchoolConnect } from "@/components/classroom/SchoolConnect";
import { useSchool } from "@/components/classroom/useSchool";
import { Dialog } from "@/components/Dialog";
import { EvaluationCourseForm } from "@/components/evaluation/EvaluationCourseForm";
import { LeaveGuard, leaveWith } from "@/components/LeaveGuard";
import e from "@/components/evaluation/evaluation.module.css";
import { PrefixForm } from "@/components/evaluation/PrefixForm";
import s from "@/components/review/review.module.css";
import { CourseRowsSkeleton } from "@/components/review/ReviewSkeleton";
import { LoadFailed } from "@/components/state/AppStates";
import { ApiError, getEvaluations, submitOpinion, submitSurvey, type EvaluationCourse } from "@/lib/api";
import { courseKey, hasLeft, leftSurveys, type EvaluationInput } from "@/lib/evaluation";
import { toast } from "@/lib/toast";

const day = (date: string) => { const [, month, date_] = date.split("-").map(Number); return `${month}월 ${date_}일`; };

/** 학교 강의평가와 강의의견. 과목마다 확인한 답만 모아 한 번에 등록한다. */
export default function EvaluationPage() {
  const { data, error, disconnected, loading, reload } = useSchool(getEvaluations, "evaluations");
  const [picked, setPicked] = useState<EvaluationCourse | null>(null);
  const [confirmed, setConfirmed] = useState<Record<string, EvaluationInput>>({});
  const [failed, setFailed] = useState<Record<string, string>>({});
  const [dirty, setDirty] = useState(false);
  const [asking, setAsking] = useState(false);
  const [sending, setSending] = useState("");

  if (disconnected) return <SchoolConnect onConnected={reload} />;
  if (error) return <LoadFailed title="강의평가를 불러오지 못했어요" desc={error} />;
  // 확인한 답도 학교에 등록하기 전에 나가면 사라진다. 목록으로 돌아갈 때는 고치던 과목이 있을 때만 묻는다
  const guard = <LeaveGuard now={[dirty, Object.keys(confirmed).length]} from={[false, 0]} />;
  if (picked) {
    const back = () => setPicked(null);
    return (
      <>
        {guard}
        <EvaluationCourseForm course={picked} first={confirmed[courseKey(picked)]} onDirty={setDirty} onBack={() => (dirty ? leaveWith(back) : back())}
          onConfirm={(input) => { setConfirmed({ ...confirmed, [courseKey(picked)]: input }); setPicked(null); window.scrollTo(0, 0); }} />
      </>
    );
  }
  const left = data?.courses.filter(hasLeft) ?? [];
  const done = data?.courses.filter((it) => !hasLeft(it)) ?? [];
  const ready = left.filter((it) => confirmed[courseKey(it)]);

  async function submit() {
    setAsking(false);
    const problems: Record<string, string> = {};
    for (const course of ready) {
      setSending(course.name);
      const { surveys, opinion } = confirmed[courseKey(course)];
      try {
        for (const { instructor, answers, written } of surveys) {
          await submitSurvey(course, { instructor, answers: Object.entries(answers).map(([number, value]) => ({ number: Number(number), value })), written });
        }
        if (opinion) await submitOpinion(course, opinion);
      } catch (err) {
        problems[courseKey(course)] = err instanceof ApiError ? err.message : "등록됐는지 확인하지 못했어요. 학사정보시스템에서 먼저 확인해 주세요.";
      }
    }
    setSending("");
    setConfirmed({});
    setFailed(problems);
    const count = ready.length - Object.keys(problems).length;
    if (count) toast(`${count}과목을 학교에 등록했어요`);
    reload();
  }
  return (
    <div className={s.page}>
      <BackLink className={`${s.back} hit`} />
      {guard}
      <h1>학교 강의평가</h1>
      {sending || loading || !data ? <>
        <p className={s.about} role="status">{sending ? `${sending} 과목을 등록하고 있어요` : "학교에서 남은 과목을 찾고 있어요"}</p>
        <CourseRowsSkeleton tail="4em" />
      </> : !data.open ? <p className={s.about}>학교가 강의평가 기간을 열면 여기에서 할 수 있어요.</p> : <>
        <p className={s.about}>{left.length ? `${left.length}과목이 남았어요.${data.to ? ` 강의평가는 ${day(data.to)}까지 할 수 있어요.` : ""}` : "모두 끝냈어요. 학교가 성적을 공개하면 내 정보에서 볼 수 있어요."}</p>
        <ul className={s.list}>
          {left.map((it) => (
            <li key={courseKey(it)}>
              <button type="button" className={s.course} onClick={() => setPicked(it)}>
                <span><b>{it.name}</b><small>{describeLeft(it)}</small></span><small>{confirmed[courseKey(it)] ? "확인했어요" : "답하기"}</small>
              </button>
              {failed[courseKey(it)] ? <p className={e.error} role="alert">{failed[courseKey(it)]}</p> : null}
            </li>
          ))}
          {done.map((it) => (
            <li key={courseKey(it)}>
              <div className={`${s.course} ${e.done}`}><span><b>{it.name}</b>{it.opinion === "UNKNOWN" ? <small>강의의견은 학사정보시스템에서 확인해 주세요</small> : null}</span><small>{it.opinion === "UNKNOWN" ? "확인 필요" : "끝냈어요"}</small></div>
            </li>
          ))}
        </ul>
        {ready.length ? <Button variant="main" className={s.go} onClick={() => setAsking(true)}>{ready.length}과목 학교에 등록하기</Button> : null}
        {left.some((it) => it.opinion === "LEFT") ? <PrefixForm /> : null}
      </>}
      <Dialog open={asking} onClose={() => setAsking(false)} title={`${ready.length}과목을 학교에 등록할까요?`}
        actions={<><Button onClick={() => setAsking(false)}>닫기</Button><Button variant="main" onClick={() => void submit()}>등록하기</Button></>}>
        학사정보시스템에 바로 등록해요. 강의평가와 실명을 숨긴 강의의견은 등록한 뒤에 고치거나 지울 수 없어요.
      </Dialog>
    </div>
  );
}

function describeLeft(course: EvaluationCourse) {
  return [leftSurveys(course) ? "강의평가" : "", course.opinion === "LEFT" ? "강의의견" : ""].filter(Boolean).join(", ") + " 남음";
}
