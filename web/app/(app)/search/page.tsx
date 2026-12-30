"use client";

import { useCallback, useEffect, useRef, useState } from "react";
import { Composer, composerNote } from "@/components/Composer";
import { Icon } from "@/components/Icon";
import { Turn, type TurnData } from "@/components/search/Turn";
import { SectionFailed } from "@/components/state/AppStates";
import { ApiError, getSaves, getSearchHistory, search } from "@/lib/api";
import { clearAsked, clearDraftQuestion, getAsked, getDraftQuestion, nextQuestionId, onDraftQuestion, setAsked, takePendingQuestion, type Asked } from "@/lib/ask";
import { reasonOf } from "@/lib/community";
import { useMe, useSetMe } from "@/lib/me";
import s from "./search.module.css";

const EXAMPLES = ["이번 주에 마감하는 장학금 알려줘", "시간표는 어디에서 짜?", "안 쓰는 책을 팔고 싶어"];
const FAILED = "지금은 답을 만들지 못했어요. 잠시 뒤 다시 시도해 주세요.";

// 질문과 답은 서버에 남고, 화면에 들어오면 지난 것을 불러와 이어서 보여 준다. 주소와 브라우저 저장소에는 넣지 않는다.
export default function SearchPage() {
  const me = useMe(), setMe = useSetMe();
  const [turns, setTurns] = useState<TurnData[]>(() => {
    const left = getAsked(me.id);
    return left ? [{ id: left.id, question: left.question, state: "loading" }] : [];
  });
  const [question, setQuestion] = useState(getDraftQuestion);
  const [saved, setSaved] = useState<ReadonlySet<string>>(new Set());
  const [used, setUsed] = useState<string[]>([]);
  const [historyLoaded, setHistoryLoaded] = useState(false);
  const [historyError, setHistoryError] = useState("");
  const input = useRef<HTMLTextAreaElement>(null);
  const thread = useRef<HTMLDivElement>(null);
  const shown = useRef(false), memberId = me.id;

  const wait = useCallback(async ({ id, question: text, answer }: Asked) => {
    // 다른 화면에 가 있으면 답을 남겨 두고, 돌아왔을 때 보여 준다
    const put = (next: TurnData) => {
      if (!shown.current) return;
      clearAsked(id);
      setTurns((now) => now.map((t) => (t.id === id ? next : t)));
    };
    try {
      const response = await answer;
      // 함수형으로 바꿔야 wait가 me에 기대지 않는다. 기대면 ask가 바뀌어 지난 질문을 다시 불러온다
      setMe((now) => now && { ...now, remainingToday: response.remainingToday, freeQuestions: response.freeQuestions ?? now.freeQuestions, credit: response.credit ?? now.credit });
      put({ id, question: text, state: "done", response, historyId: response.historyId });
    } catch (err) {
      // 400은 서버 문구를 그대로, 그 밖(503, 연결 실패)은 다시 시도할 수 있다
      const bad = err instanceof ApiError && err.status === 400;
      put({ id, question: text, state: "error", message: bad ? err.message : FAILED, canRetry: !bad });
    }
  }, [setMe]);
  const run = useCallback((id: number, text: string) => {
    const next = { id, memberId, question: text, answer: search(text) }; // 앞 질문과 답은 싣지 않는다
    setAsked(next);
    setTurns((now) => (now.some((t) => t.id === id) ? now.map((t) => (t.id === id ? { id, question: text, state: "loading" } : t)) : [...now, { id, question: text, state: "loading" }]));
    void wait(next);
  }, [memberId, wait]);
  const ask = useCallback((text: string) => { setQuestion(""); run(nextQuestionId(), text); }, [run]);

  const loadHistory = useCallback(() => {
    // 지난 질문의 id는 음수라 새 질문과 겹치지 않는다. 못 읽어도 새 질문은 할 수 있다
    getSearchHistory().then((rows) => {
      const past = rows.map((r, i): TurnData => ({ id: i - rows.length, question: r.question, askedAt: r.askedAt, state: "done", response: r.response, historyId: r.id, rating: r.rating, feedbackReason: r.feedbackReason, reported: r.reported }));
      setTurns((now) => [...past, ...now.filter((t) => t.id > 0)]);
      setHistoryLoaded(true);
    }, (err) => setHistoryError(reasonOf(err)));
  }, []);

  useEffect(() => {
    shown.current = true;
    // 출처의 책갈피가 처음부터 맞게 보이도록 저장한 공지를 읽어 둔다. 못 읽으면 모두 저장 안 한 것으로 보인다
    getSaves().then((rows) => setSaved(new Set(rows.map((r) => r.id))), () => {});
    loadHistory();
    // 홈에서 물은 질문이 있으면 꺼내서 바로 묻는다
    const left = getAsked(memberId), pending = takePendingQuestion();
    if (left) void wait(left);
    // eslint-disable-next-line react-hooks/set-state-in-effect -- 들어올 때 한 번만 묻는다
    if (pending) ask(pending);
    // 공지에서 왔으면 칸에 글이 차 있다. 다음에 열 때는 비어 있게 지운다
    if (getDraftQuestion()) input.current?.focus();
    clearDraftQuestion();
    return () => { shown.current = false; };
  }, [ask, loadHistory, memberId, wait]);
  useEffect(() => onDraftQuestion(() => {
    setQuestion(getDraftQuestion());
    clearDraftQuestion();
    // 전체 메뉴가 닫히며 초점을 돌려준 뒤에 옮긴다
    setTimeout(() => input.current?.focus());
  }), []);
  // 새 차례가 붙으면 그 차례로 화면을 옮긴다
  useEffect(() => {
    if (turns.length) thread.current?.lastElementChild?.scrollIntoView({ block: "start", behavior: "smooth" });
  }, [turns.length]);

  const busy = turns.some((t) => t.state === "loading");
  // 다녀온 사이에 끝난 답은 지난 질문에도 들어 있어 한 번만 보인다
  const answered = new Set(turns.flatMap((t) => (t.id > 0 && t.state === "done" && t.historyId ? [t.historyId] : [])));
  const rows = turns.filter((t) => t.id > 0 || t.state !== "done" || !t.historyId || !answered.has(t.historyId));
  return (
    <div className={s.sr}>
      <div className={s.thread} ref={thread} aria-live="polite">
        {historyError ? <SectionFailed message={`지난 질문을 불러오지 못했어요. ${historyError}`} onRetry={() => { setHistoryError(""); loadHistory(); }} /> : null}
        {historyLoaded && turns.length === 0 ? <p className={s.sub}>물어본 질문과 답이 여기에 모여요.</p> : null}
        {rows.map((t) => <Turn key={t.id} turn={t} saved={saved} onRetry={() => run(t.id, t.question)} />)}
      </div>
      <Composer variant="thread" value={question} onChange={setQuestion} onAsk={(q) => { setUsed([...used, q]); ask(q); }} busy={busy} examples={EXAMPLES.filter((it) => !used.includes(it))} inputRef={input}>
        <p className={composerNote}><span>질문마다 따로 답해요</span><span className={s.credit}><Icon name="coin" size={16} />{me.freeQuestions ? <>오늘 무료 질문 <b>{me.freeQuestions.toLocaleString("ko-KR")}번</b> · </> : null}남은 크레딧 <b>{me.credit.toLocaleString("ko-KR")}</b>{me.freeQuestions ? null : <> · 질문 {me.remainingToday.toLocaleString("ko-KR")}번</>}</span></p>
      </Composer>
    </div>
  );
}
