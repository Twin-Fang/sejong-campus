import Link from "next/link";
import { Button } from "@/components/Button";
import { adviceOf, type Result, type Subject } from "@/lib/registration";
import s from "./registration.module.css";
import ui from "@/components/ui.module.css";

const seconds = (value: number) => `${value.toFixed(1)}초`;

/** 연습 결과: 몇 과목을 잡았는지, 어디에서 시간이 걸렸는지, 다음에 무엇을 줄이면 좋을지 */
export function ResultView({ subjects, result, onAgain, onLeave }: { subjects: Subject[]; result: Result; onAgain: () => void; onLeave: () => void }) {
  const of = (key: string) => result.attempts.filter((it) => it.key === key);
  const got = subjects.filter((it) => of(it.lecture.key).some((a) => a.outcome === "SUCCESS")).length;
  const wrong = result.attempts.filter((it) => it.outcome === "WRONG_CODE").length;
  return (
    <>
      <p className={ui.state} data-on="">연습 결과</p>
      <h1>{subjects.length}과목 가운데 <em>{got}과목</em>을 신청했어요</h1>
      <p className={s.about}>{adviceOf(result)}</p>
      <dl className={s.nums}>
        <div><dt>전체 시간</dt><dd>{seconds(result.finishedAt)}</dd></div>
        <div><dt>검색 누르기</dt><dd>{seconds(result.searchedAt)}</dd></div>
        <div><dt>대기</dt><dd>{seconds(result.waited)}</dd></div>
        <div><dt>재조회</dt><dd>{seconds(result.refreshed)}</dd></div>
        <div><dt>코드 틀림</dt><dd>{wrong}번</dd></div>
      </dl>
      <h2>과목별 결과</h2>
      <ul className={s.list}>
        {subjects.map(({ lecture, closesAt }) => {
          const tries = of(lecture.key), last = tries.find((it) => it.outcome === "SUCCESS") ?? tries.at(-1);
          const ok = last?.outcome === "SUCCESS";
          return <li key={lecture.key}><span><b>{lecture.name}</b><small>{last ? `${seconds(last.endedAt)}에 ${ok ? "신청했어요" : "눌렀어요"}. ` : ""}자리는 {seconds(closesAt)}에 찼어요.</small></span><em data-ok={ok ? "" : undefined}>{ok ? "성공" : "마감"}</em></li>;
        })}
      </ul>
      <p className={s.start}><Button variant="main" onClick={onAgain}>다시 연습하기</Button></p>
      <p className={s.acts}><Button variant="link" onClick={onLeave}>다른 과목으로 연습하기</Button><Link href="/timetable">시간표 짜기</Link></p>
    </>
  );
}
