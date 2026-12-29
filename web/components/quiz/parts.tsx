"use client";

import { useEffect, useRef, useState, type SyntheticEvent } from "react";
import { Icon } from "@/components/Icon";
import type { QuizCounts, QuizRank, QuizReveal, QuizRoomQuestion } from "@/lib/api";
import { ANSWER_LENGTH, secondsText, waitText } from "@/lib/quiz";
import s from "./quiz.module.css";

const TICK_MS = 100, HURRY_MS = 5000;
type Clock = { until: string | number; /** 서버의 지금 시각 */ now: () => number };

/** 그때까지 남은 시간 */
function useLeft({ until, now }: Clock): number | null {
  const [left, setLeft] = useState<number | null>(null);
  useEffect(() => {
    const tick = () => setLeft(Math.max(0, (typeof until === "string" ? Date.parse(until) : until) - now()));
    const first = setTimeout(tick, 0), timer = setInterval(tick, TICK_MS);
    return () => { clearTimeout(first); clearInterval(timer); };
  }, [until, now]);
  return left;
}
/** 방장을 기다리는 시간 "2:41" */
export function Wait(clock: Clock) {
  const left = useLeft(clock);
  return <b className={s.clock}>{left === null ? "3:00" : waitText(left)}</b>;
}
/** 문제가 나오기 전의 셋, 둘, 하나 */
export function Ready(clock: Clock) {
  const left = useLeft(clock);
  return <b role="timer">{Math.max(1, Math.ceil((left ?? 3000) / 1000))}</b>;
}
export function Timer({ seconds, ...clock }: Clock & { seconds: number }) {
  const left = useLeft(clock) ?? seconds * 1000;
  return <div className={s.timer} role="timer" aria-label={`${Math.ceil(left / 1000)}초 남았어요`} data-hurry={left <= HURRY_MS ? "" : undefined}><div><i style={{ transform: `scaleX(${Math.min(1, left / seconds / 1000)})` }} /></div><b>{Math.ceil(left / 1000)}</b></div>;
}

/** 문제 사진. 누르면 크게 보인다. 큰 화면에서는 세로로 긴 사진을 문제 옆에 둔다 */
export function Photo({ src }: { src: string }) {
  const zoom = useRef<HTMLDialogElement>(null), [tall, setTall] = useState(false);
  const fit = (image: HTMLImageElement | null) => { if (image?.naturalWidth) setTall(image.naturalHeight > image.naturalWidth); };
  /* eslint-disable @next/next/no-img-element */
  return (
    <>
      <button type="button" className={s.photo} data-tall={tall ? "" : undefined} aria-label="문제 사진 크게 보기" onClick={() => zoom.current?.showModal()}><img ref={fit} src={src} alt="문제 사진" onLoad={(e: SyntheticEvent<HTMLImageElement>) => fit(e.currentTarget)} /></button>
      <dialog ref={zoom} className={s.zoom} aria-label="문제 사진" onClick={() => zoom.current?.close()}><img src={src} alt="문제 사진" /><button type="button" aria-label="닫기"><Icon name="no" size={28} /></button></dialog>
    </>
  );
  /* eslint-enable @next/next/no-img-element */
}

export const Mark = ({ answer }: { answer: string }) => <svg className={s.mark} viewBox="0 0 100 100" aria-hidden="true">{answer === "O" ? <circle cx="50" cy="50" r="38" /> : <path d="M18 18 82 82M82 18 18 82" />}</svg>;

type Pick = { value: string; /** 이미 냈다 */ sent: boolean; onChange: (value: string) => void; onSubmit: () => void };
/** 답 고르기. pick이 없으면 진행만 하거나 구경하는 화면이다 */
export function Answers({ question: { number, kind, choices, myAnswer }, pick }: { question: QuizRoomQuestion; pick?: Pick }) {
  if (kind === "SHORT") {
    if (!pick) return <p className={s.sub}>함께 푸는 사람들이 답을 적고 있어요</p>;
    if (pick.sent) return <div className={s.answer} data-picked=""><em><Icon name="check" size={22} /></em><span>{myAnswer ?? pick.value}</span><small>낸 답</small></div>;
    return (
      <form className={s.short} onSubmit={(e) => { e.preventDefault(); pick.onSubmit(); }}>
        <input className={s.input} aria-label="답" placeholder="답을 적어 주세요" maxLength={ANSWER_LENGTH} autoComplete="off" enterKeyHint="send" value={pick.value} onChange={(e) => pick.onChange(e.target.value)} />
        <p className={s.note}>띄어쓰기와 대소문자는 달라도 맞아요</p>
      </form>
    );
  }
  const mine = pick?.sent ? myAnswer ?? pick.value : pick?.value, options = kind === "OX" ? ["O", "X"] : choices!.map((_, i) => String(i + 1));
  const row = (value: string) => (kind === "OX" ? <Mark answer={value} /> : <><em>{value}</em><span>{choices![Number(value) - 1]}</span></>);
  return (
    <div className={kind === "OX" ? s.ox : s.choices} role={pick ? "radiogroup" : undefined} aria-label={pick ? "답" : undefined}>
      {options.map((value) => {
        const look = { className: kind === "OX" ? undefined : s.answer, "data-picked": mine === value ? "" : undefined, "data-off": pick?.sent && mine !== value ? "" : undefined };
        return pick ? <label key={value} {...look}><input type="radio" className={s.hidden} name={`answer-${number}`} aria-label={kind === "OX" ? value : undefined} checked={mine === value} disabled={pick.sent} onChange={() => pick.onChange(value)} />{row(value)}</label>
          : <div key={value} {...look}>{row(value)}</div>;
      })}
    </div>
  );
}

// 비율은 내지 않은 사람까지 함께 푸는 전체가 기준이다. 반올림해서 합이 100이 아닐 수 있다
const Share = ({ count, all }: { count: number; all: number }) => <span className={s.share}><b>{Math.round((count / Math.max(all, 1)) * 100)}%</b> · {count}명</span>;
const MINE = <span className={s.mine}>내 답</span>;
function Line({ mark, text, count, counts, right, mine }: { mark: React.ReactNode; text: string; count: number; counts: QuizCounts; right: boolean; mine: boolean }) {
  return <div className={s.answer} data-result="" data-right={right ? "" : undefined} data-wrong={!right && mine ? "" : undefined} data-off={right ? undefined : ""}><em>{mark}</em><span>{text}{mine ? MINE : null}<i><u style={{ transform: `scaleX(${count / Math.max(counts.players, 1)})` }} /></i></span><Share count={count} all={counts.players} /></div>;
}
/** 끝난 문제의 정답과, 답마다 고른 비율과 인원 */
export function Outcome({ question: { kind, choices, answers, myAnswer, myCorrect }, counts }: { question: QuizReveal; counts: QuizCounts }) {
  const right = <Icon name="check" size={20} />;
  return (
    <div className={s.outcome}>
      {kind === "OX" ? (
        <div className={s.ox}>{["O", "X"].map((it) => <div key={it} data-right={answers.includes(it) ? "" : undefined} data-off={answers.includes(it) ? undefined : ""}><Mark answer={it} /><span className={s.hidden}>{it}{answers.includes(it) ? " 정답" : ""}</span><Share count={counts.choices![it]} all={counts.players} />{myAnswer === it ? MINE : null}</div>)}</div>
      ) : kind === "CHOICE" ? choices.map((it, i) => { const value = String(i + 1), isRight = answers.includes(value); return <Line key={value} mark={isRight ? right : value} text={it} count={counts.choices![value]} counts={counts} right={isRight} mine={myAnswer === value} />; })
        : <><Line mark={right} text={answers.join(", ")} count={counts.correct} counts={counts} right mine={myCorrect === true} /><Line mark={<Icon name="no" size={18} />} text={`틀린 답${myCorrect === false ? `: ${myAnswer}` : ""}`} count={counts.wrong} counts={counts} right={false} mine={myCorrect === false} /></>}
      {counts.unanswered ? <p className={s.unanswered}><span>제출하지 않은 사람</span><Share count={counts.unanswered} all={counts.players} /></p> : null}
    </div>
  );
}
export const Explanation = ({ text }: { text: string }) => (text ? <div className={s.explanation}><b>해설</b><p>{text}</p></div> : null);

/** 실명이 같은 사람은 학과와 학번을 작게 붙인다 */
export const Name = ({ of: { name, nameDetail } }: { of: { name: string; nameDetail: string | null } }) => <span className={s.name}>{name}{nameDetail ? <small>{nameDetail}</small> : null}</span>;
const score = ({ correctCount, timeMillis }: QuizRank) => (correctCount ? `${correctCount}개 · ${secondsText(timeMillis)}` : "0개");
export function Ranks({ ranks, changes = false }: { ranks: QuizRank[]; /** 앞 문제에서 몇 계단 오르내렸는지도 보인다 */ changes?: boolean }) {
  return (
    <ol className={s.ranks}>
      {ranks.map((it) => <li key={it.id} data-mine={it.mine ? "" : undefined}><b>{it.rank}</b><Name of={it} />{changes ? <i>{it.rankChange ? <><span aria-hidden="true">{it.rankChange > 0 ? "▲" : "▼"}{Math.abs(it.rankChange)}</span><span className={s.hidden}>{Math.abs(it.rankChange)}계단 {it.rankChange > 0 ? "올랐어요" : "내려갔어요"}</span></> : null}</i> : null}<small>{score(it)}</small></li>)}
    </ol>
  );
}
/** 1위를 가운데 높이 둔다. 칸이 좁아 이름 옆에 이어 쓰면 학과가 낱말 가운데서 끊겨서, 학과와 학번을 한 줄씩 놓고 긴 학과는 줄인다 */
export function Podium({ ranks }: { ranks: QuizRank[] }) {
  return <ol className={s.podium}>{ranks.slice(0, 3).map((it, i) => <li key={it.id} data-place={i + 1}><b>{it.rank}</b><strong>{it.name}</strong>{it.nameDetail?.split(" ").map((part) => <small key={part} className={s.detail}>{part}</small>)}<small>{score(it)}</small><i /></li>)}</ol>;
}
