"use client";

import { Button, Paper, Progress } from "@mantine/core";
import { useCallback, useState } from "react";
import { Chip } from "@/components/Chip";
import { getAnswerFeedbacks, getAnswerFeedbackSummary, type AnswerFeedback, type AnswerFeedbackReason, type AnswerRating } from "@/lib/api";
import { FEEDBACK_REASONS } from "@/lib/answerFeedback";
import { useAdmin } from "../adminMe";
import { AdminLink as Link } from "../AdminLink";
import a from "../admin.module.css";
import d from "../dashboard.module.css";
import { fullTime } from "../members/format";
import m from "../members/members.module.css";
import { PagedList } from "../members/PagedList";
import { QuestionBody } from "../members/QuestionList";
import { useLoad } from "../useLoad";
import s from "./feedback.module.css";

const NO_REASON = "이유를 고르지 않았어요";
const RATINGS: [AnswerRating, string][] = [["DISLIKE", "싫어요"], ["LIKE", "좋아요"]];
const ENOUGH = 30; // 이보다 적으면 한두 건에도 비율이 크게 흔들린다
const count = (n: number) => `${n.toLocaleString("ko-KR")}건`;
const percent = (n: number, total: number) => Math.round((n / total) * 100);

function Share({ label, value, total }: { label: string; value: number; total: number }) {
  return (
    <li>
      <span>{label}</span><strong>{count(value)} · {percent(value, total)}%</strong>
      <Progress value={percent(value, total)} aria-label={label} />
    </li>
  );
}
const FewNote = ({ total }: { total: number }) => total < ENOUGH ? <p className={m.meta}>아직 {count(total)}이라 더 모은 뒤 판단하는 게 좋아요.</p> : null;

function Summary({ data }: { data: Awaited<ReturnType<typeof getAnswerFeedbackSummary>> }) {
  const { owner } = useAdmin();
  const { likes, dislikes, reasons, comparing, currentChosen, candidateChosen } = data;
  const rated = likes + dislikes, chosen = currentChosen + candidateChosen;
  const unexplained = dislikes - Object.values(reasons).reduce((sum, n) => sum + n, 0);
  return (
    <div className={d.board}>
      <Paper withBorder component="section" className={d.panel}>
        <h2>만족도</h2>
        {rated ? <>
          <p className={s.rate}>{percent(likes, rated)}%</p>
          <p className={m.meta}>평가 {count(rated)} 중 좋아요 {count(likes)}, 싫어요 {count(dislikes)}</p>
          <FewNote total={rated} />
        </> : <p className={d.empty}>학생이 답변을 평가하면 여기에 보여요</p>}
      </Paper>
      <Paper withBorder component="section" className={d.panel}>
        <h2>싫어요 이유</h2>
        {dislikes ? (
          <ul className={s.shares}>
            {(Object.keys(FEEDBACK_REASONS) as AnswerFeedbackReason[]).map((key) => <Share key={key} label={FEEDBACK_REASONS[key]} value={reasons[key] ?? 0} total={dislikes} />)}
            {unexplained ? <Share label={NO_REASON} value={unexplained} total={dislikes} /> : null}
          </ul>
        ) : <p className={d.empty}>싫어요를 받으면 이유가 여기에 보여요</p>}
      </Paper>
      <Paper withBorder component="section" className={d.panel}>
        <h2>지침 비교</h2>
        {!comparing ? <p className={d.empty}>비교할 새 지침을 등록하면 학생이 어느 답을 고르는지 볼 수 있어요</p>
          : chosen ? <>
            <ul className={s.shares}>
              <Share label="지금 지침" value={currentChosen} total={chosen} />
              <Share label="새 지침" value={candidateChosen} total={chosen} />
            </ul>
            <FewNote total={chosen} />
          </> : <p className={d.empty}>비교하고 있어요. 학생이 답을 고르면 여기에 보여요</p>}
        {/* 답변 지침이 있는 "AI 답변"은 설정에서 처음 열리는 묶음이다 */}
        {owner ? <Button component={Link} href="/admin/settings" variant="default" mt={16}>답변 지침 고치기</Button> : null}
      </Paper>
    </div>
  );
}

function Feedback({ feedback: { question: q, rating, reason, ratedAt } }: { feedback: AnswerFeedback }) {
  return (
    <li>
      <strong>{rating === "LIKE" ? "좋아요" : reason ? FEEDBACK_REASONS[reason] : NO_REASON}</strong>
      <p className={m.meta}><Link href={`/admin/members/${q.memberId}`}>{q.studentId} {q.name}</Link> 님이 {fullTime(ratedAt)}에 평가했어요</p>
      <QuestionBody question={q} />
    </li>
  );
}

/** 학생이 남긴 답변 평가. 지침은 자동으로 바뀌지 않고 관리자가 보고 고친다. */
export default function AnswerFeedbackPage() {
  const { data, error, reload } = useLoad(getAnswerFeedbackSummary);
  const [rating, setRating] = useState<AnswerRating>("DISLIKE");
  const load = useCallback((page: number) => getAnswerFeedbacks(rating, page), [rating]);
  return (
    <>
      <h1 className={d.hidden}>답변 평가</h1>
      {error ? <div role="alert"><p>{error}</p><Button variant="default" onClick={() => void reload()}>다시 시도하기</Button></div>
        : data ? <Summary data={data} /> : <p role="status">불러오고 있어요</p>}
      <Paper withBorder component="section" className={m.panel}>
        <h2>평가받은 답변</h2>
        <div className={`${a.chips} ${s.ratings}`} role="group" aria-label="평가 종류">
          {RATINGS.map(([key, label]) => <Chip key={key} selected={rating === key} onClick={() => setRating(key)}>{label}</Chip>)}
        </div>
        {/* 종류마다 새로 만들어 앞 목록의 늦은 응답이 섞이지 않는다 */}
        <PagedList key={rating} load={load} unit="건" empty={rating === "DISLIKE" ? "싫어요를 받은 답변이 여기에 모여요" : "좋아요를 받은 답변이 여기에 모여요"}>
          {(rows) => <ul className={m.list}>{rows.map((x) => <Feedback key={x.question.id} feedback={x} />)}</ul>}
        </PagedList>
      </Paper>
    </>
  );
}
