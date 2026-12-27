import type { RecruitApplication } from "@/lib/api";
import s from "./clubs.module.css";

/** 지원서와 참석 신청서의 질문과 답. urlOf는 사진으로 받은 답의 주소를 준다 */
export const Answers = ({ answers, urlOf }: { answers: NonNullable<RecruitApplication["answers"]>; urlOf?: (fileId: string) => string }) => (
  <dl className={s.answers}>
    {answers.map(({ question, values }) => (
      <div key={question.id}>
        <dt>{question.content}</dt>
        {/* eslint-disable-next-line @next/next/no-img-element -- 로그인 쿠키로 받는 사진이라 Next 이미지 서버를 거치지 않는다 */}
        <dd>{question.kind === "PHOTO" && values.length && urlOf ? <a href={urlOf(values[0])} target="_blank" rel="noopener noreferrer"><img src={urlOf(values[0])} alt={`${question.content} (새 창에서 크게 보기)`} className={s.thumb} /></a> : values.join(", ") || "답하지 않았어요"}</dd>
      </div>
    ))}
  </dl>
);
