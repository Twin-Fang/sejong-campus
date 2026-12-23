import Link from "next/link";
import type { AdminQuestion } from "@/lib/api";
import { fullTime } from "./format";
import s from "./members.module.css";

const NO_ANSWER = { ANSWERED: "", NOT_FOUND: "찾지 못했어요.", LIST_ONLY: "관련 공지 목록만 보여 줬어요." };

/** 학생이 한 질문과 받은 답. showMember면 누가 물었는지도 보인다. */
export function QuestionList({ items, showMember = false }: { items: AdminQuestion[]; showMember?: boolean }) {
  return (
    <ul className={s.list}>
      {items.map((q) => (
        <li key={q.id}>
          <strong>{q.question}</strong>
          <p className={s.answer}>{q.response.sentences.map((x) => x.text).join(" ") || NO_ANSWER[q.response.status]}</p>
          <p className={s.meta}>{fullTime(q.askedAt)}{showMember ? <> · <Link href={`/admin/members/${q.memberId}`}>{q.studentId} {q.name}</Link></> : null}</p>
        </li>
      ))}
    </ul>
  );
}
