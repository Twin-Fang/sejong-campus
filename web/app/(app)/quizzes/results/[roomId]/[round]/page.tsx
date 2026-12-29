"use client";

import { useParams } from "next/navigation";
import { useCallback, useState } from "react";
import { BackLink } from "@/components/BackLink";
import { Button } from "@/components/Button";
import { Icon } from "@/components/Icon";
import { Explanation, Outcome, Photo, Ranks } from "@/components/quiz/parts";
import s from "@/components/quiz/quiz.module.css";
import { Skeleton, Waiting } from "@/components/Skeleton";
import { LoadFailed, Missing } from "@/components/state/AppStates";
import { ApiError, getQuizResult, quizImageUrl, type QuizReveal } from "@/lib/api";
import { kindName, QUIZ_RESULTS, sayAnswer, sayAnswers, secondsText, stoppedText, upTo } from "@/lib/quiz";
import { useLoad } from "@/lib/useLoad";
import { dayLabel } from "@/lib/when";

const FIRST_RANKS = 8;

/** 방장이 보는 문제. 누르면 답마다 고른 비율과 해설이 펼쳐진다 */
function Asked({ question }: { question: QuizReveal }) {
  const [open, setOpen] = useState(false), counts = question.counts!, rate = counts.correct / Math.max(counts.players, 1);
  return (
    <li>
      <h3><button type="button" aria-expanded={open} onClick={() => setOpen(!open)}>
        <small>{question.number}번 · {kindName(question.kind)}</small>{question.text}
        <span className={s.rate}><i><u style={{ transform: `scaleX(${rate})` }} /></i><b>{Math.round(rate * 100)}%</b><span>{counts.players}명 중 {counts.correct}명</span><Icon name="down" size={18} /></span>
      </button></h3>
      {open ? <>{question.imageUrl ? <Photo src={quizImageUrl(question.imageUrl)} /> : null}<Outcome question={question} counts={counts} /><Explanation text={question.explanation} /></> : null}
    </li>
  );
}
/** 참여자가 보는 문제 */
function Solved({ question }: { question: QuizReveal }) {
  const { number, text, imageUrl, explanation, myAnswer, myCorrect, myMillis } = question;
  return (
    <li>
      <h3><small>{number}번 · <b data-right={myCorrect ? "" : undefined}>{myCorrect ? "맞혔어요" : myAnswer !== null ? "아쉬워요" : "답을 내지 않았어요"}</b>{myMillis !== null ? ` · ${secondsText(myMillis)}` : ""}</small>{text}</h3>
      {imageUrl ? <Photo src={quizImageUrl(imageUrl)} /> : null}
      <dl>{myAnswer !== null ? <><dt>내 답</dt><dd>{sayAnswer(question, myAnswer)}</dd></> : null}<dt>정답</dt><dd data-right="">{sayAnswers(question)}</dd></dl>
      <Explanation text={explanation} />
    </li>
  );
}

/** 지난 결과 하나. 만든 사람은 문제마다 맞힌 비율을, 푼 사람은 내 답과 해설을 본다 */
export default function QuizResultPage() {
  const { roomId, round } = useParams<{ roomId: string; round: string }>(), { value: result, error, failure } = useLoad(useCallback(() => getQuizResult(roomId, round), [roomId, round]));
  const [part, setPart] = useState<"questions" | "ranks">("questions"), [all, setAll] = useState(false);
  if (failure instanceof ApiError && [400, 404].includes(failure.status)) return <Missing title="지난 결과를 찾지 못했어요" />;
  if (error) return <LoadFailed title="지난 결과를 불러오지 못했어요" desc={error} />;
  if (!result) return <div className={s.page}><Waiting><h1 className={s.title}><Skeleton w="8em" /></h1><Skeleton w="100%" h="300px" radius="16" /></Waiting></div>;
  const { host, ranking, questions, playerCount } = result, mine = ranking.find((it) => it.mine), stopped = stoppedText(result.finishReason);
  const average = (ranking.reduce((sum, it) => sum + it.correctCount, 0) / Math.max(ranking.length, 1)).toFixed(1);
  return (
    <div className={`${s.page} ${s.wider}`} data-own-bar="">
      <BackLink className={s.back} home={QUIZ_RESULTS} label="지난 결과" />
      <h1 className={s.title}>{result.roomName}</h1>
      <p className={s.sub}>{dayLabel(result.finishedAt)} · {playerCount}명 · {upTo(result)}{host ? ` · 한 사람이 평균 ${average}개를 맞혔어요` : ""}</p>
      {stopped ? <p className={s.sub}>{stopped}</p> : null}
      {mine ? <div className={`${s.myRank} ${s.aside}`}><strong>{mine.rank}위</strong><p>{playerCount}명 가운데 {mine.correctCount}문제를 맞혔어요</p></div> : null}
      <div className={`${s.tabs} ${s.phoneOnly}`} role="group" aria-label="볼 것"><button type="button" aria-pressed={part === "questions"} onClick={() => setPart("questions")}>{host ? "문제" : "내 답과 해설"}</button><button type="button" aria-pressed={part === "ranks"} onClick={() => setPart("ranks")}>순위</button></div>
      <div className={s.result} data-part={part}>
        <section><h2>{host ? "문제마다 맞힌 비율" : "내 답과 해설"}</h2><ol className={s.asked}>{questions.map((it) => (host ? <Asked key={it.number} question={it} /> : <Solved key={it.number} question={it} />))}</ol></section>
        <section><h2>순위</h2><Ranks ranks={all ? ranking : ranking.slice(0, FIRST_RANKS)} />{!all && ranking.length > FIRST_RANKS ? <Button className={s.more} onClick={() => setAll(true)}>{ranking.length - FIRST_RANKS}명 더 보기</Button> : null}</section>
      </div>
    </div>
  );
}
