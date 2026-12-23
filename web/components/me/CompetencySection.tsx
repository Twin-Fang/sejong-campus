"use client";

import { useEffect, useState } from "react";
import s from "@/app/(app)/account.module.css";
import { Button } from "@/components/Button";
import { ApiError, consentCompetency, getCompetency, type Competency, type CompetencyScore } from "@/lib/api";
import { toast } from "@/lib/toast";
import c from "./competency.module.css";

const BASES = [{ key: "majorAverage", label: "우리 학과" }, { key: "gradeAverage", label: "같은 학년" }] as const;
const points = (value: number) => Math.round(value).toLocaleString("ko-KR");

/** 두드림 역량 점수: 회원 사이의 순위와, 역량마다 학교 평균과의 차이. 점수는 로그인할 때 서버가 받아 둔다. */
export function CompetencySection() {
  const [found, setFound] = useState<Competency | null>(null);
  const [failed, setFailed] = useState(false);
  const [busy, setBusy] = useState(false);
  useEffect(() => {
    let alive = true;
    getCompetency().then((value) => { if (alive) setFound(value); }, () => { if (alive) setFailed(true); });
    return () => { alive = false; };
  }, []);

  async function agree() {
    if (busy) return;
    setBusy(true);
    try {
      await consentCompetency();
      setFound({ consented: true, result: null });
    } catch (err) {
      toast(err instanceof ApiError ? err.message : "지금은 동의를 저장하지 못했어요. 잠시 뒤 다시 시도해 주세요.");
    } finally {
      setBusy(false);
    }
  }
  return (
    <section className={s.sec}>
      <h2>내 역량 점수</h2>
      {found?.result ? <Scores result={found.result} />
        : found?.consented ? <p className={s.none}>로그아웃한 뒤 다시 로그인하면 두드림에서 점수를 받아 와요.</p>
        : found ? (
          <>
            <p className={s.none}>두드림의 내 역량 점수를 학교 평균, 다른 회원과 비교해 드려요. 다른 회원에게 내 이름과 학번은 보이지 않아요.</p>
            <p className={c.agree}><Button variant="main" onClick={agree}>동의하고 점수 받기</Button></p>
          </>
        )
        : failed ? <p className={s.none}>지금은 역량 점수를 불러오지 못했어요. 잠시 뒤 다시 열어 주세요.</p> : null}
    </section>
  );
}

function Scores({ result }: { result: NonNullable<Competency["result"]> }) {
  const [base, setBase] = useState<(typeof BASES)[number]>(BASES[0]);
  const { total, scores, ranking } = result;
  const average = (score: CompetencyScore) => score[base.key];
  // 기준을 바꿔도 내 막대의 길이가 그대로이게 두 평균을 모두 넣고 가장 큰 값을 100%로 잡는다
  const most = Math.max(1, ...scores.flatMap((it) => [it.mine, it.majorAverage, it.gradeAverage]));
  const at = (value: number) => `${(value / most) * 100}%`;
  const best = scores.reduce((a, b) => (b.mine > a.mine ? b : a));
  const short = scores.reduce((a, b) => (average(b) - b.mine > average(a) - a.mine ? b : a));
  return (
    <>
      <dl className={s.nums}>
        {ranking ? <div><dt>회원 {ranking.memberCount}명 가운데</dt><dd>상위 {ranking.topPercent}%</dd></div> : null}
        <div><dt>역량 총점</dt><dd>{points(total)}</dd></div>
      </dl>
      <p className={s.none}>
        {!ranking ? "역량 점수를 받은 회원이 5명 모이면 내 순위도 보여 드려요."
          : ranking.gapToNext === null ? "지금 1등이에요. 자리를 지켜 보세요." : `${points(ranking.gapToNext)}점만 더 모으면 바로 위 경쟁자를 따라잡아요.`}
      </p>
      <p className={c.bases} role="group" aria-label="비교할 평균">
        {BASES.map((it) => <button key={it.key} type="button" aria-pressed={it.key === base.key} onClick={() => setBase(it)}>{it.label}</button>)}
      </p>
      <ul className={c.rows}>
        {scores.map((it) => (
          <li key={it.name}>
            <b>{it.name}</b>
            <span className={c.track} aria-hidden="true"><i style={{ width: at(it.mine) }} /><u style={{ left: at(average(it)) }} /></span>
            <span><strong>{points(it.mine)}</strong> · 평균 {points(average(it))}</span>
          </li>
        ))}
      </ul>
      <p className={c.key}><span>내 점수</span><span>{base.label} 평균</span></p>
      <p className={s.none}>
        {best.mine > 0 ? `가장 강한 역량은 ${best.name}이에요. `.replace(/(사고|관리)이에요/, "$1예요") : ""}
        {average(short) > short.mine ? `평균까지 가장 많이 남은 역량은 ${short.name}, ${points(average(short) - short.mine)}점이에요.` : "모든 역량이 평균을 넘었어요."}
      </p>
    </>
  );
}
