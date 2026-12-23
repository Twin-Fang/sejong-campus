"use client";

import { useRef, useState } from "react";
import { Button } from "@/components/Button";
import type { SearchResponse } from "@/lib/api";
import { splitWhen } from "@/lib/highlight";
import { ReportAnswer } from "./ReportAnswer";
import { SourceList, sourceRowId } from "./SourceList";
import s from "@/app/(app)/search/search.module.css";

/** askedAt은 서버에서 불러온 지난 질문에만 있다. historyId가 없으면 신고할 답변이 없다. */
export type TurnData = { id: number; question: string; askedAt?: string } & (
  | { state: "loading" }
  | { state: "done"; response: SearchResponse; historyId?: string | null; reported?: boolean }
  | { state: "error"; message: string; canRetry: boolean }
);

const ASKED = new Intl.DateTimeFormat("ko-KR", { month: "long", day: "numeric", hour: "numeric", minute: "2-digit", timeZone: "Asia/Seoul" });

const LIST_ONLY_SAY = {
  DAILY_LIMIT: "질문할 크레딧이 모자라요. 내일 들어오면 크레딧을 받을 수 있어요. 지금은 관련 공지를 보여 드려요.",
  BUDGET: "오늘은 질문이 많아 답을 쉬고 있어요. 크레딧은 쓰지 않았어요. 지금은 관련 공지를 보여 드려요.",
};

function Marked({ text }: { text: string }) {
  return <>{splitWhen(text).map((p, i) => (p.mark ? <mark key={i}>{p.text}</mark> : p.text))}</>;
}

/** 묻고 답하기 한 번. 내가 물은 말은 오른쪽 말풍선, 답은 그 아래 왼쪽에 풀어서 그린다. */
export function Turn({ turn, saved, onRetry }: { turn: TurnData; saved: ReadonlySet<string>; onRetry: () => void }) {
  const [on, setOn] = useState<number | null>(null);
  const flash = useRef<ReturnType<typeof setTimeout>>(undefined);

  // 출처 번호를 누르면 아래 그 출처 줄로 옮겨 가 잠깐 짚어 준다
  function jump(e: React.MouseEvent, n: number) {
    e.preventDefault();
    const row = document.getElementById(sourceRowId(turn.id, n));
    row?.scrollIntoView({ block: "nearest", behavior: "smooth" });
    row?.querySelector("a")?.focus({ preventScroll: true });
    setOn(n);
    clearTimeout(flash.current);
    flash.current = setTimeout(() => setOn(null), 1400);
  }

  function body() {
    if (turn.state === "loading") return <p className={s.wait} role="status"><i /><i /><i />찾고 있어요</p>;
    if (turn.state === "error") {
      return <><p className={s.msg} role="alert">{turn.message}</p>{turn.canRetry ? <Button className={s.retry} onClick={onRetry}>다시 시도하기</Button> : null}</>;
    }
    const r = turn.response;
    if (r.status === "NOT_FOUND") return <><p className={s.msg}>찾지 못했어요.</p><p className={s.sub}>찾아본 방법: {r.searched.join(", ")}</p></>;
    if (r.status === "LIST_ONLY") {
      return <>
        <p className={s.msg}>{LIST_ONLY_SAY[r.listReason ?? "DAILY_LIMIT"]}</p>
        {r.sources.length > 0 ? <SourceList turnId={turn.id} sources={r.sources} saved={saved} on={on} /> : <p className={s.sub}>관련 공지를 찾지 못했어요.</p>}
      </>;
    }
    const numberOf = (sid: string) => r.sources.findIndex((x) => x.sid === sid) + 1;
    return <>
      <p className={s.steps}>{r.steps.map((st) => <span key={st.label}>{st.label} · {st.count}건</span>)}</p>
      <div className={s.ans}>
        {r.sentences.map((st, i) => {
          // 마지막 낱말은 출처 번호와 묶어서, 번호만 다음 줄로 떨어지지 않게 한다. 형광펜 조각은 가르지 않는다
          const pieces = splitWhen(st.text), last = pieces.at(-1);
          const tail = last && !last.mark ? last.text.slice(last.text.lastIndexOf(" ") + 1) : "";
          return (
            <p key={i}>
              <Marked text={st.text.slice(0, st.text.length - tail.length)} />
              <span className={s.tail}>
                {tail}
                {st.sources.map(numberOf).filter((n) => n > 0).map((n) => (
                  <a key={n} href={`#${sourceRowId(turn.id, n)}`} aria-label={`출처 ${n}`} onClick={(e) => jump(e, n)}
                    onPointerEnter={() => setOn(n)} onPointerLeave={() => setOn(null)} onFocus={() => setOn(n)} onBlur={() => setOn(null)}>{n}</a>
                ))}
              </span>
            </p>
          );
        })}
      </div>
      {r.nextAction ? <div className={s.next}><h3>다음에 할 일</h3><p><Marked text={r.nextAction} /></p></div> : null}
      <h3 className={s.h}>출처</h3>
      <SourceList turnId={turn.id} sources={r.sources} saved={saved} on={on} />
    </>;
  }
  return (
    <article className={s.turn} data-turn="">
      {turn.askedAt ? <time className={s.asked} dateTime={turn.askedAt}>{ASKED.format(new Date(turn.askedAt))}</time> : null}
      <p className={s.me}>{turn.question}</p>
      <div>
        {body()}
        {turn.state === "done" && turn.historyId ? <ReportAnswer key={turn.historyId} historyId={turn.historyId} reported={!!turn.reported} /> : null}
      </div>
    </article>
  );
}
