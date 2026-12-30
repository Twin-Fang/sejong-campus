"use client";

import { Badge, Button, Paper } from "@mantine/core";
import { useParams } from "next/navigation";
import { useCallback, useState } from "react";
import { dismissQuizReports, getAdminQuiz, hideQuiz, restoreQuiz } from "@/lib/api";
import { AdminLink as Link } from "../../AdminLink";
import { refreshPending } from "../../AdminNav";
import { useAct } from "../../clubs/useAct";
import { Facts } from "../../members/[id]/Facts";
import { fullTime } from "../../members/format";
import s from "../../members/members.module.css";
import { useLoad } from "../../useLoad";
import { Questions, ReasonModal, Reports, studentOf } from "../parts";

/** 퀴즈 하나 */
export default function AdminQuizPage() {
  const { id } = useParams<{ id: string }>(), { data, error, reload } = useLoad(useCallback(() => getAdminQuiz(id), [id])), { act, busy } = useAct(), [hiding, setHiding] = useState(false);
  if (error) return <div role="alert"><p>{error}</p><Button component={Link} href="/admin/quizzes" variant="default">퀴즈로</Button></div>;
  if (!data) return <p role="status">불러오고 있어요</p>;
  const { quiz, questions, reports } = data;
  async function run(action: () => Promise<unknown>, done: string) {
    if (await act(action, done)) setHiding(false);
    refreshPending();
    await reload();
  }
  return (
    <>
      <Link href="/admin/quizzes" className={s.back}>퀴즈로</Link>
      <div className={s.head}>
        <h1>{quiz.title || "제목 없는 퀴즈"}</h1><Badge color={quiz.hiddenReason ? "orange" : quiz.completed ? "green" : "gray"}>{quiz.hiddenReason ? "숨겼어요" : quiz.completed ? "보여요" : "만드는 중"}</Badge>
        <div className={s.acts}>{quiz.hiddenReason ? <Button variant="default" disabled={busy} onClick={() => void run(() => restoreQuiz(id), "되돌렸어요")}>되돌리기</Button> : <Button color="crimson" onClick={() => setHiding(true)}>숨기기</Button>}</div>
      </div>
      <Paper withBorder component="section" className={s.panel}>
        <h2>퀴즈 정보</h2>
        <Facts items={[["만든 학생", studentOf(quiz)], ["만든 때", fullTime(quiz.createdAt)], ["고친 때", fullTime(quiz.updatedAt)], ["문제", `${quiz.questionCount}개`], ["만든 방", `${quiz.roomCount}개`], ...(quiz.hiddenReason ? [["숨긴 까닭", quiz.hiddenReason] as [string, string]] : [])]} />
      </Paper>
      <Reports reports={reports} busy={busy} onDismiss={() => void run(() => dismissQuizReports(id), "문제없음으로 뒀어요")} />
      <Questions place="quiz" id={id} questions={questions} />
      {hiding ? <ReasonModal title="퀴즈를 숨길까요?" desc="만든 학생만 볼 수 있고 새 방을 열 수 없어요. 이 퀴즈로 열린 방도 함께 닫아요. 언제든 되돌릴 수 있어요." placeholder="예: 다른 학생을 놀리는 문제가 있어요" to="만든 학생" label="숨기기" busy={busy} onSubmit={(reason) => void run(() => hideQuiz(id, reason), "숨겼어요")} onClose={() => setHiding(false)} /> : null}
    </>
  );
}
