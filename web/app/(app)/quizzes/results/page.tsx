"use client";

import Link from "next/link";
import { useState } from "react";
import { BackLink } from "@/components/BackLink";
import { Icon } from "@/components/Icon";
import { MenuIcon } from "@/components/MenuIcon";
import s from "@/components/quiz/quiz.module.css";
import { Skeleton, THREE, Waiting } from "@/components/Skeleton";
import { SectionFailed } from "@/components/state/AppStates";
import ui from "@/components/ui.module.css";
import { getQuizResults } from "@/lib/api";
import { quizResultPath, QUIZZES, upTo } from "@/lib/quiz";
import { useLoad } from "@/lib/useLoad";
import { dayLabel } from "@/lib/when";

/** 지난 결과. 함께 푼 방장의 것은 두 곳에 모두 나온다 */
export default function QuizResultsPage() {
  const { value, error, retry } = useLoad(getQuizResults), [picked, setPicked] = useState<boolean | null>(null);
  // 만든 것이 없고 푼 것만 있으면 푼 것부터 보인다
  const made = picked ?? (!value?.length || value.some((it) => it.host)), shown = value?.filter((it) => (made ? it.host : it.myRank !== null));
  return (
    <div className={s.page} data-own-bar="">
      <BackLink className={s.back} home={QUIZZES} label="퀴즈" />
      <h1 className={s.title}>지난 결과</h1>
      <div className={s.tabs} role="group" aria-label="볼 결과"><button type="button" aria-pressed={made} onClick={() => setPicked(true)}>내가 만든 퀴즈</button><button type="button" aria-pressed={!made} onClick={() => setPicked(false)}>내가 푼 퀴즈</button></div>
      {error ? <SectionFailed message={`지난 결과를 불러오지 못했어요. ${error}`} onRetry={retry} />
        : !shown ? <Waiting>{THREE.map((it) => <div key={it} className={s.row}><span><Skeleton w="50%" /><small><Skeleton w="30%" /></small></span></div>)}</Waiting>
        : shown.length ? shown.map((it) => (
          <Link key={`${it.roomId}${it.round}`} href={quizResultPath(it.roomId, it.round)} className={s.row}>
            <span>{it.roomName}<small>{dayLabel(it.finishedAt)} · {it.playerCount}명{made ? ` · ${upTo(it)}` : ` 중 ${it.myRank}위 · ${it.completedCount}문제 중 ${it.myCorrectCount}개`}</small></span><Icon name="next" size={20} />
          </Link>
        )) : (
          <div className={s.empty}>
            <MenuIcon name="quiz" size={72} />
            <h2>{made ? "방을 열어 함께 풀어 보세요" : "퀴즈 방에서 함께 풀어 보세요"}</h2>
            <p>{made ? "퀴즈가 끝나면 순위와 맞힌 비율이 여기에 쌓여요" : "퀴즈가 끝나면 내 답과 해설이 여기에 쌓여요"}</p>
            <Link href={QUIZZES} className={`${ui.btn} ${ui.danger}`}>{made ? "내 퀴즈 보기" : "코드로 들어가기"}</Link>
          </div>
        )}
    </div>
  );
}
