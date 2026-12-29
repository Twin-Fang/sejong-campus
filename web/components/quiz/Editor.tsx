"use client";

import { useRouter, useSearchParams } from "next/navigation";
import { useCallback, useEffect, useRef, useState } from "react";
import { MakeWithAi } from "@/components/ai/MakeWithAi";
import { Button } from "@/components/Button";
import { Icon } from "@/components/Icon";
import { leaveWith, useAskLeave } from "@/components/LeaveGuard";
import { AI_SOURCE } from "@/lib/aiConnect";
import { ApiError, completeQuiz, getQuiz, putQuiz, uploadAttachment, uploadedUrl, type Quiz, type QuizDraft, type QuizQuestion } from "@/lib/api";
import { prepare } from "@/lib/attachments";
import { attempt, reasonOf } from "@/lib/community";
import { useKept } from "@/lib/kept";
import { ANSWER_LENGTH, blankQuestion, CHOICE_LENGTH, EXPLANATION_LENGTH, kindName, KINDS, MAX_ANSWERS, MAX_CHOICES, MAX_QUESTIONS, MIN_CHOICES, plain, QUIZZES, SECONDS, TEXT_LENGTH, TITLE_LENGTH, toBody } from "@/lib/quiz";
import { toast, toastError } from "@/lib/toast";
import { Mark, Photo } from "./parts";
import s from "./quiz.module.css";

const SAVE_DELAY_MS = 700, SHOWN_MISSING = 3;
/** 지운 문제를 되돌릴 수 있는 동안에는 저장을 미룬다. 저장하면 그 문제의 사진이 서버에서 지워진다 */
const UNDO_MS = 5500;

/** 화면에서 고치는 것. base는 서버에서 마지막으로 받은 updatedAt이고, 로그인이 풀려 적던 것을 남길 때도 함께 남는다 */
type Editing = QuizDraft & { base: { current: string } };
const editingOf = ({ title, questions, updatedAt }: Quiz): Editing => ({ title, questions, base: { current: updatedAt } });

/** 적는 대로 저장한다. 저장은 한 번에 하나씩 하고, 그사이 적은 것은 이어서 저장한다. 다른 곳에서 고쳤으면 멈추고 새 내용을 불러올 때까지 기다린다 */
function useAutosave(quiz: Quiz) {
  const { id } = quiz, [first] = useState(() => editingOf(quiz));
  const [draft, setDraft] = useKept<Editing>("quiz", first), [missing, setMissing] = useState(quiz.missing), [failed, setFailed] = useState(""), [changed, setChanged] = useState(false);
  const latest = useRef(draft), lacking = useRef(quiz.missing), saved = useRef(first), running = useRef<Promise<boolean> | null>(null), timer = useRef<ReturnType<typeof setTimeout>>(undefined), heldUntil = useRef(0);
  const stopped = useRef(false), /** 보냈지만 저장했는지 모르는 것. 이것부터 다시 보내야 내가 저장한 것을 남이 고친 것으로 보지 않는다 */ unsure = useRef<Editing | null>(null);
  const flush = useCallback((): Promise<boolean> => {
    clearTimeout(timer.current);
    if (running.current) return running.current;
    if (stopped.current) return Promise.resolve(false);
    if (saved.current === latest.current) return Promise.resolve(true);
    const run = async () => {
      try {
        while (saved.current !== latest.current) {
          const sending = (unsure.current ??= latest.current);
          const next = await putQuiz(id, toBody(sending), sending.base.current);
          unsure.current = null;
          sending.base.current = next.updatedAt;
          saved.current = sending;
          lacking.current = next.missing;
          setMissing(next.missing);
        }
        setFailed("");
        return true;
      } catch (err) {
        if (err instanceof ApiError && err.status < 500) unsure.current = null;
        stopped.current = err instanceof ApiError && err.reason === "QUIZ_CHANGED";
        setChanged(stopped.current);
        setFailed(stopped.current ? "" : reasonOf(err));
        return false;
      } finally {
        running.current = null;
      }
    };
    return (running.current = run());
  }, [id]);
  const show = useCallback((next: Quiz) => {
    saved.current = latest.current = editingOf(next);
    lacking.current = next.missing;
    stopped.current = false;
    setDraft(latest.current);
    setMissing(next.missing);
    setChanged(false);
  }, [setDraft]);
  useEffect(() => {
    latest.current = draft;
    if (draft === saved.current) return;
    timer.current = setTimeout(() => void flush(), Math.max(SAVE_DELAY_MS, heldUntil.current - Date.now()));
    return () => clearTimeout(timer.current);
  }, [draft, flush]);
  useEffect(() => {
    const onVisibility = async () => {
      if (!(await flush()) || document.hidden) return;
      const { current: seen } = latest, { current: base } = seen.base;
      // 받지 못해도 저장할 때 서버가 다시 견준다
      const next = await getQuiz(id).catch(() => null);
      if (next && next.updatedAt !== base && latest.current === seen && seen.base.current === base) show(next);
    };
    document.addEventListener("visibilitychange", onVisibility);
    return () => { document.removeEventListener("visibilitychange", onVisibility); void flush(); };
  }, [id, flush, show]);
  return { draft, setDraft, missing, /** 저장한 것에 빠진 것이 없는지 */ isReady: () => !lacking.current.length, failed, /** 다른 곳에서 고쳐서 저장을 멈췄는지 */ changed, reload: () => attempt(async () => show(await getQuiz(id))), flush, hold: () => { heldUntil.current = Date.now() + UNDO_MS; } };
}

/** 단답형에서 인정할 답 */
function AnswerTags({ answers, onChange }: { answers: string[]; onChange: (answers: string[]) => void }) {
  const [text, setText] = useState(""), input = useRef<HTMLInputElement>(null);
  function add() {
    const next = text.trim();
    input.current?.focus();
    if (!plain(next)) return;
    setText("");
    if (answers.some((it) => plain(it) === plain(next))) return toast("이미 더한 답이에요");
    onChange([...answers, next]);
  }
  return (
    <>
      {answers.length ? <ul className={s.tags}>{answers.map((it, i) => <li key={it}>{it}<button type="button" aria-label={`${it} 빼기`} onClick={() => onChange(answers.filter((_, at) => at !== i))}><Icon name="no" size={16} /></button></li>)}</ul> : null}
      {answers.length < MAX_ANSWERS ? <form className={s.add} onSubmit={(e) => { e.preventDefault(); add(); }}><input ref={input} className={s.input} aria-label="인정할 답" maxLength={ANSWER_LENGTH} autoComplete="off" placeholder={answers.length ? "다른 표현도 적어 보세요" : "예: 큐"} value={text} onChange={(e) => setText(e.target.value)} /><Button type="submit">더하기</Button></form> : null}
      <p className={s.note}>띄어쓰기와 대소문자는 달라도 맞아요. 한글과 영어처럼 다르게 쓰는 답은 따로 더해 주세요.</p>
    </>
  );
}

function QuestionForm({ question, number, onChange }: { question: QuizQuestion; number: number; onChange: (change: Partial<QuizQuestion>) => void }) {
  const { kind, text, choices, answers, seconds, imageId, explanation } = question, [uploading, setUploading] = useState(false), file = useRef<HTMLInputElement>(null);
  async function upload(e: React.ChangeEvent<HTMLInputElement>) {
    const chosen = e.target.files?.[0];
    e.target.value = "";
    if (!chosen) return;
    setUploading(true);
    await attempt(async () => onChange({ imageId: (await uploadAttachment(await prepare(chosen), "QUIZ_IMAGE")).id }));
    setUploading(false);
  }
  const cut = (at: number) => { const right = Number(answers[0]) - 1; onChange({ choices: choices.filter((_, i) => i !== at), answers: !answers.length || right === at ? [] : [String(right > at ? right : right + 1)] }); };
  const radio = (value: string, label: string) => <input type="radio" className={s.hidden} name={`right-${number}`} aria-label={label} checked={answers[0] === value} onChange={() => onChange({ answers: [value] })} />;
  return (
    <>
      <div className={s.tabs} role="group" aria-label="문제 종류">{KINDS.map((it) => <button key={it.value} type="button" aria-pressed={it.value === kind} onClick={() => { if (it.value !== kind) onChange({ kind: it.value, answers: [], choices: choices.length ? choices : blankQuestion().choices }); }}>{it.label}</button>)}</div>
      <label className={s.field}><span>{number}번 문제</span><textarea className={s.input} rows={2} maxLength={TEXT_LENGTH} placeholder={kind === "OX" ? "맞는지 틀린지 고를 수 있는 문장을 적어 주세요" : "무엇을 물어볼까요?"} value={text} onChange={(e) => onChange({ text: e.target.value })} /></label>
      <div className={s.field}>
        <span>사진 <small>넣지 않아도 돼요</small></span>
        <div className={s.photoEdit}>
          {imageId ? <Photo key={imageId} src={uploadedUrl(imageId)} /> : null}
          <Button disabled={uploading} onClick={() => file.current?.click()}><Icon name="photo" size={20} />{uploading ? "올리고 있어요" : imageId ? "사진 바꾸기" : "사진 넣기"}</Button>
          {imageId ? <Button disabled={uploading} onClick={() => onChange({ imageId: null })}>사진 빼기</Button> : null}
          <input ref={file} type="file" accept="image/jpeg,image/png,image/webp" hidden aria-label="문제 사진 고르기" onChange={(e) => void upload(e)} />
        </div>
      </div>
      {kind === "OX" ? <fieldset className={s.field}><legend>정답</legend><div className={s.pickOx}>{["O", "X"].map((it) => <label key={it}>{radio(it, it)}<Mark answer={it} /></label>)}</div></fieldset>
        : kind === "CHOICE" ? (
          <fieldset className={s.field}>
            <legend>보기 <small>번호를 누르면 정답이 돼요</small></legend>
            {choices.map((it, i) => (
              <div key={i} className={s.choiceEdit}>
                <label>{radio(String(i + 1), `${i + 1}번을 정답으로 고르기`)}<i>{answers[0] === String(i + 1) ? <Icon name="check" size={18} /> : i + 1}</i></label>
                <textarea className={s.input} rows={1} maxLength={CHOICE_LENGTH} aria-label={`${i + 1}번 보기`} placeholder={`${i + 1}번 보기`} value={it} onChange={(e) => onChange({ choices: choices.map((old, at) => (at === i ? e.target.value : old)) })} />
                {choices.length > MIN_CHOICES ? <button type="button" className={s.icon} aria-label={`${i + 1}번 보기 지우기`} onClick={() => cut(i)}><Icon name="no" size={20} /></button> : null}
              </div>
            ))}
            {choices.length < MAX_CHOICES ? <button type="button" className={s.plus} onClick={() => onChange({ choices: [...choices, ""] })}><Icon name="plus" size={20} />보기 더하기</button> : null}
          </fieldset>
        ) : <div className={s.field}><span>정답으로 인정할 답</span><AnswerTags answers={answers} onChange={(next) => onChange({ answers: next })} /></div>}
      <div className={s.field}><span>푸는 시간</span><div className={s.chips} role="group" aria-label="푸는 시간">{SECONDS.map((it) => <button key={it} type="button" aria-pressed={it === seconds} onClick={() => onChange({ seconds: it })}>{it}초</button>)}</div></div>
      <label className={s.field}><span>해설 <small>넣지 않아도 돼요. 정답을 보일 때 함께 보여요</small></span><textarea className={s.input} rows={2} maxLength={EXPLANATION_LENGTH} placeholder="왜 그 답인지 적어 보세요" value={explanation} onChange={(e) => onChange({ explanation: e.target.value })} /></label>
    </>
  );
}

/** 퀴즈 하나를 고친다. 넓은 화면은 문제 목록과 문제를 나란히, 휴대폰은 하나씩 보인다. 고르는 문제는 주소의 q라 휴대폰의 뒤로 가기로 목록에 돌아온다 */
export function Editor({ quiz }: { quiz: Quiz }) {
  const { draft, setDraft, missing, isReady, failed, changed, reload, flush, hold } = useAutosave(quiz), { title, questions } = draft, router = useRouter();
  const params = useSearchParams(), q = Number(params.get("q")), open = q > 0 && questions.length > 0, at = Math.min(Math.max(q, 1), questions.length) - 1, question = questions[at], pushed = useRef(false);
  // 문제를 고르면 주소가 바뀌어서 처음 연 때의 것을 기억한다
  const [isAiDraft] = useState(params.get("from") === AI_SOURCE && !quiz.completed), isBlank = !questions.some((it) => it.text || it.imageId || it.answers.length || it.choices.some(Boolean));
  const [checked, setChecked] = useState(false), [busy, setBusy] = useState(false), leaving = useAskLeave(failed !== "" || changed, "저장하지 못한 내용이 있어요", "지금 나가면 마지막으로 저장한 뒤에 적은 내용이 사라져요.", "계속 쓰기");
  const change = (next: (now: QuizQuestion[]) => QuizQuestion[]) => setDraft((now) => ({ ...now, questions: next(now.questions) }));

  function select(index: number) {
    const url = `?q=${index + 1}`;
    if (open) history.replaceState(null, "", url);
    else { history.pushState(null, "", url); pushed.current = true; }
  }
  function toList() {
    if (pushed.current) history.back();
    else history.replaceState(null, "", location.pathname);
    pushed.current = false;
  }
  function addQuestion() {
    if (questions.length >= MAX_QUESTIONS) return toastError(`문제는 ${MAX_QUESTIONS}개까지 만들 수 있어요.`);
    change((now) => [...now, blankQuestion(question?.kind)]);
    select(questions.length);
  }
  function removeQuestion() {
    const phone = matchMedia("(max-width: 760px)").matches;
    hold();
    change((now) => now.filter((_, i) => i !== at));
    if (phone) toList();
    else select(Math.max(at - 1, 0));
    toast("문제를 지웠어요", "undone", { label: "되돌리기", onClick: () => {
      change((now) => now.toSpliced(at, 0, question));
      if (!phone) select(at);
    } });
  }
  function moveUp() {
    change((now) => now.with(at - 1, now[at]).with(at, now[at - 1]));
    select(at - 1);
  }
  async function leave() {
    if (failed || changed) return leaveWith(() => router.push(QUIZZES));
    if (await flush()) router.push(QUIZZES);
  }
  async function finish() {
    setBusy(true);
    if (await flush()) {
      if (isReady() && await attempt(() => completeQuiz(quiz.id))) {
        toast("다 만들었어요. 이제 방을 열 수 있어요");
        router.push(QUIZZES);
        return;
      }
      setChecked(true);
      scrollTo({ top: 0 });
    }
    setBusy(false);
  }

  return (
    <div className={`${s.page} ${s.editor} ${s.docked}`} data-open={open ? "" : undefined} data-own-bar="">
      <div className={s.editTop}>
        <button type="button" className={`${s.back} ${s.listOnly}`} onClick={() => void leave()}><Icon name="arrow" />퀴즈</button>
        <button type="button" className={`${s.back} ${s.openOnly}`} onClick={toList}><Icon name="arrow" />{at + 1}번 문제<small>전체 {questions.length}문제</small></button>
        {failed ? <p role="alert">저장하지 못했어요. {failed} <button type="button" onClick={() => void flush()}>다시 시도하기</button></p> : <p>{changed ? "저장을 멈췄어요" : "적는 대로 저장해요"}</p>}
        <div className={`${s.dock} ${s.listOnly}`}><Button variant="main" disabled={busy} onClick={() => void finish()}>다 만들었어요</Button></div>
      </div>
      {changed ? <div className={s.changed} role="alert"><p><strong>다른 곳에서 고친 내용이 있어요</strong>불러오면 여기서 저장하지 못한 내용은 사라져요.</p><Button onClick={() => void reload()}>새 내용 불러오기</Button></div> : null}
      <div className={s.edit}>
        <aside>
          <h1 className={s.hidden}>퀴즈 고치기</h1>
          {quiz.hiddenReason ? <p className={s.strip}>신고로 숨겨진 퀴즈예요. 내용을 고치면 확인한 뒤 다시 쓸 수 있어요. 까닭: {quiz.hiddenReason}</p> : null}
          {isAiDraft ? <div className={s.aiDraft}><Icon name="todo" /><p><strong>AI가 만든 초안이에요</strong>문제와 정답을 확인하고 완성해 주세요.</p></div> : null}
          {(checked || isAiDraft) && missing.length ? <div className={s.missing} role="alert">조금만 더 채우면 돼요<ul>{missing.slice(0, SHOWN_MISSING).map((it) => <li key={it.message}>{it.number === null ? it.message : <button type="button" onClick={() => select(it.number! - 1)}>{it.message}</button>}</li>)}</ul>{missing.length > SHOWN_MISSING ? <small>외 {missing.length - SHOWN_MISSING}개</small> : null}</div> : null}
          <input className={`${s.input} ${s.quizTitle}`} aria-label="퀴즈 제목" placeholder="퀴즈 제목을 적어 주세요" maxLength={TITLE_LENGTH} value={title} onChange={(e) => setDraft((now) => ({ ...now, title: e.target.value }))} />
          {isBlank ? <MakeWithAi className={s.row} /> : null}
          <h2>문제 {questions.length}개</h2>
          <ol className={s.outline}>{questions.map((it, i) => <li key={i}><button type="button" data-on={i === at ? "" : undefined} onClick={() => select(i)}><b>{i + 1}</b><span><span>{it.text || "문제를 적어 주세요"}</span><small>{kindName(it.kind)} · {it.seconds}초{it.imageId ? " · 사진" : ""}{it.explanation ? " · 해설" : ""}</small></span></button></li>)}</ol>
          <button type="button" className={s.plus} onClick={addQuestion}><Icon name="plus" size={20} />문제 더하기</button>
        </aside>
        <section>
          {question ? (
            <>
              <QuestionForm key={at} question={question} number={at + 1} onChange={(next) => change((now) => now.map((it, i) => (i === at ? { ...it, ...next } : it)))} />
              <div className={s.tools}><Button disabled={at === 0} onClick={moveUp}>앞으로 옮기기</Button><Button onClick={removeQuestion}>문제 지우기</Button></div>
              <div className={`${s.dock} ${s.phoneOnly}`}><Button variant="main" onClick={() => (at < questions.length - 1 ? select(at + 1) : addQuestion())}>{at < questions.length - 1 ? "다음 문제 고치기" : "문제 더하기"}</Button></div>
            </>
          ) : <p className={s.sub}>‘문제 더하기’를 눌러 첫 문제를 만들어 보세요</p>}
        </section>
      </div>
      {leaving.dialog}
    </div>
  );
}
