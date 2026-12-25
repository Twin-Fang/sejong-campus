"use client";

import { useCallback, useEffect, useRef, useState } from "react";
import { Composer, composerNote } from "@/components/Composer";
import { Icon } from "@/components/Icon";
import { Turn, type TurnData } from "@/components/search/Turn";
import { SectionFailed } from "@/components/state/AppStates";
import { ApiError, getSaves, getSearchHistory, search } from "@/lib/api";
import { clearDraftQuestion, getDraftQuestion, takePendingQuestion } from "@/lib/ask";
import { reasonOf } from "@/lib/community";
import { useMe, useSetMe } from "@/lib/me";
import s from "./search.module.css";

const EXAMPLE = "이번 주에 마감하는 장학금 알려줘";
const FAILED = "지금은 답을 만들지 못했어요. 잠시 뒤 다시 시도해 주세요.";

// 질문과 답은 서버에 남고, 화면에 들어오면 지난 것을 불러와 이어서 보여 준다. 주소와 브라우저 저장소에는 넣지 않는다.
export default function SearchPage() {
  const me = useMe(), setMe = useSetMe();
  const [turns, setTurns] = useState<TurnData[]>([]);
  const [question, setQuestion] = useState(getDraftQuestion);
  const [saved, setSaved] = useState<ReadonlySet<string>>(new Set());
  const [exampleUsed, setExampleUsed] = useState(false);
  const [historyLoaded, setHistoryLoaded] = useState(false);
  const [historyError, setHistoryError] = useState("");
  const input = useRef<HTMLTextAreaElement>(null);
  const thread = useRef<HTMLDivElement>(null);
  const nextId = useRef(1);

  const run = useCallback(async (id: number, text: string) => {
    const put = (next: TurnData) => setTurns((now) => now.map((t) => (t.id === id ? next : t)));
    put({ id, question: text, state: "loading" });
    try {
      const response = await search(text); // 앞 질문과 답은 싣지 않는다
      // 함수형으로 바꿔야 run이 me에 기대지 않는다. 기대면 ask가 바뀌어 지난 질문을 다시 불러온다
      setMe((now) => now && { ...now, remainingToday: response.remainingToday, credit: response.credit ?? now.credit });
      put({ id, question: text, state: "done", response, historyId: response.historyId });
    } catch (err) {
      // 400은 서버 문구를 그대로, 그 밖(503, 연결 실패)은 다시 시도할 수 있다
      const bad = err instanceof ApiError && err.status === 400;
      put({ id, question: text, state: "error", message: bad ? err.message : FAILED, canRetry: !bad });
    }
  }, [setMe]);
  const ask = useCallback((text: string) => {
    const id = nextId.current++;
    setTurns((now) => [...now, { id, question: text, state: "loading" }]);
    setQuestion("");
    void run(id, text);
  }, [run]);

  const loadHistory = useCallback(() => {
    // 지난 질문의 id는 음수라 새 질문과 겹치지 않는다. 못 읽어도 새 질문은 할 수 있다
    getSearchHistory().then((rows) => {
      const past = rows.map((r, i): TurnData => ({ id: i - rows.length, question: r.question, askedAt: r.askedAt, state: "done", response: r.response, historyId: r.id, rating: r.rating, feedbackReason: r.feedbackReason, reported: r.reported }));
      setTurns((now) => [...past, ...now.filter((t) => t.id > 0)]);
      setHistoryLoaded(true);
    }, (err) => setHistoryError(reasonOf(err)));
  }, []);

  useEffect(() => {
    // 출처의 책갈피가 처음부터 맞게 보이도록 저장한 공지를 읽어 둔다. 못 읽으면 모두 저장 안 한 것으로 보인다
    getSaves().then((rows) => setSaved(new Set(rows.map((r) => r.id))), () => {});
    loadHistory();
    // 홈에서 물은 질문이 있으면 꺼내서 바로 묻는다
    const pending = takePendingQuestion();
    if (pending) ask(pending);
    // 공지에서 왔으면 칸에 글이 차 있다. 다음에 열 때는 비어 있게 지운다
    if (getDraftQuestion()) input.current?.focus();
    clearDraftQuestion();
  }, [ask, loadHistory]);
  // 새 차례가 붙으면 그 차례로 화면을 옮긴다
  useEffect(() => {
    if (turns.length) thread.current?.lastElementChild?.scrollIntoView({ block: "start", behavior: "smooth" });
  }, [turns.length]);

  const busy = turns.some((t) => t.state === "loading");
  return (
    <div className={s.sr}>
      <div className={s.thread} ref={thread} aria-live="polite">
        {historyError ? <SectionFailed message={`지난 질문을 불러오지 못했어요. ${historyError}`} onRetry={() => { setHistoryError(""); loadHistory(); }} /> : null}
        {historyLoaded && turns.length === 0 ? <p className={s.sub}>물어본 질문과 답이 여기에 모여요.</p> : null}
        {turns.map((t) => <Turn key={t.id} turn={t} saved={saved} onRetry={() => void run(t.id, t.question)} />)}
      </div>
      <Composer variant="thread" value={question} onChange={setQuestion} onAsk={(q) => { if (q === EXAMPLE) setExampleUsed(true); ask(q); }} busy={busy} examples={exampleUsed ? [] : [EXAMPLE]} inputRef={input}>
        <p className={composerNote}><span>질문마다 따로 답해요</span><span className={s.credit}><Icon name="coin" size={16} />남은 크레딧 <b>{me.credit.toLocaleString("ko-KR")}</b> · 질문 {me.remainingToday.toLocaleString("ko-KR")}번</span></p>
      </Composer>
    </div>
  );
}
