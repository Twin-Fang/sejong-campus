import type { RecruitApplication } from "@/lib/api";
import s from "./clubs.module.css";

/** 지원서의 질문과 답 */
export const Answers = ({ answers }: { answers: NonNullable<RecruitApplication["answers"]> }) => (
  <dl className={s.answers}>{answers.map(({ question, values }) => <div key={question.id}><dt>{question.content}</dt><dd>{values.join(", ") || "답하지 않았어요"}</dd></div>)}</dl>
);
