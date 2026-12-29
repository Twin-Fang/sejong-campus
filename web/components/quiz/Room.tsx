"use client";

import Link from "next/link";
import { useRouter } from "next/navigation";
import { useEffect, useRef, useState, type ReactNode } from "react";
import { Button } from "@/components/Button";
import { Sheet } from "@/components/community/Sheet";
import { Dialog } from "@/components/Dialog";
import { QrCode } from "@/components/friend/QrCode";
import { ChatSheet, ReportSheet } from "@/components/game/RoomSheets";
import { Icon, type IconName } from "@/components/Icon";
import { Skeleton, Waiting } from "@/components/Skeleton";
import { LoadFailed } from "@/components/state/AppStates";
import ui from "@/components/ui.module.css";
import { answerQuiz, ApiError, endQuiz, goNextQuiz, joinQuizRoom, playQuizAgain, quizImageUrl, reportQuizRoom, shareQuizRoom, stopQuizQuestion, type QuizRoom } from "@/lib/api";
import { attempt, reasonOf } from "@/lib/community";
import { useMaybeMe } from "@/lib/me";
import { kindName, QUIZ_RESULTS, quizResultPath, quizRoomPath, QUIZZES, sayAnswer, sayAnswers, secondsText, stoppedText } from "@/lib/quiz";
import { copyLink, share } from "@/lib/share";
import { useQuizRoom } from "@/lib/useQuizRoom";
import { JoinSheet } from "./JoinSheet";
import { Answers, Explanation, Name, Outcome, Photo, Podium, Ranks, Ready, Timer, Wait } from "./parts";
import s from "./quiz.module.css";

type Step = "menu" | "join" | "send" | "report" | "reportQuiz" | "reportRoom" | "leave" | "end" | null;
const HOST_RANKS = 5, FINAL_RANKS = 10, NEAR_RANKS = 3, KEYBOARD_MIN = 100;

/** 가운데에 그림과 글, 할 일 하나 */
function Gone({ icon, title, children, action }: { icon: IconName; title: string; children: ReactNode; action: ReactNode }) {
  return <div className={s.gone}><span><Icon name={icon} size={40} /></span><h1>{title}</h1><p role="status">{children}</p>{action}</div>;
}
/** 닫혔거나 사라진 방. 관리자가 닫은 까닭은 방장에게만 온다 */
function Closed({ room }: { room?: QuizRoom }) {
  const { host, closeReason, finishReason } = room ?? {}, over = finishReason === "COMPLETED";
  return (
    <Gone icon="lock" title="닫힌 방이에요" action={<Link href={over ? QUIZ_RESULTS : QUIZZES} className={`${ui.btn} ${ui.danger}`}>{over ? "지난 결과 보기" : host ? "내 퀴즈 보기" : "퀴즈로 가기"}</Link>}>
      {closeReason ? `까닭: ${closeReason}` : over ? "퀴즈가 끝나고 하루가 지나 방이 닫혔어요. 순위와 해설은 지난 결과에 있어요."
        : finishReason === "HOST_LOST" ? (host ? "3분이 지나 방이 닫혔어요. 같은 퀴즈로 언제든 다시 열 수 있어요." : "방장이 돌아오지 않아 방이 닫혔어요. 새 방이 열리면 다시 들어올 수 있어요.")
        : finishReason === "HOST_ENDED" ? (host ? "방을 닫았어요. 같은 퀴즈로 언제든 다시 열 수 있어요." : "방장이 방을 닫았어요. 새 방이 열리면 다시 들어올 수 있어요.")
        : "새 방이 열리면 다시 들어올 수 있어요."}
    </Gone>
  );
}

/** 함께 푸는 퀴즈 방. 로그인하지 않았거나 시작한 뒤에 왔으면 구경한다 */
export function Room({ id }: { id: string }) {
  const me = useMaybeMe(), state = useQuizRoom(id, me !== null), { room, failure } = state;
  if (failure instanceof ApiError && [400, 404].includes(failure.status)) return <Closed />;
  if (!room) return failure ? <LoadFailed title="방을 불러오지 못했어요" desc={reasonOf(failure)} /> : <div className={s.page}><Waiting><h1 className={s.title}><Skeleton w="8em" /></h1><Skeleton w="100%" h="300px" radius="16" /></Waiting></div>;
  if (room.phase === "CLOSED") return <Closed room={room} />;
  // 한 번 더 풀면 창과 고르던 답을 처음으로 돌린다
  return <Playing key={room.round} room={room} state={state} name={me?.name ?? null} />;
}

/** 아이폰은 자판이 화면을 가려도 화면의 높이를 그대로 둔다. 제출하기가 자판 위에 보이게 보이는 만큼으로 줄인다 */
function useAboveKeyboard() {
  const ref = useRef<HTMLDivElement>(null);
  useEffect(() => {
    const view = window.visualViewport;
    if (!view) return;
    const fit = () => {
      const covered = view.scale === 1 && innerHeight - view.height > KEYBOARD_MIN;
      ref.current?.style.setProperty("top", covered ? `${view.offsetTop}px` : "");
      ref.current?.style.setProperty("height", covered ? `${view.height}px` : "");
    };
    view.addEventListener("resize", fit);
    view.addEventListener("scroll", fit);
    return () => { view.removeEventListener("resize", fit); view.removeEventListener("scroll", fit); };
  }, []);
  return ref;
}

function Playing({ room, state, name }: { room: QuizRoom; state: ReturnType<typeof useQuizRoom>; /** 로그인하지 않았으면 null */ name: string | null }) {
  const { id, host, joined, phase, question, reveal, ranking, questionCount, completedCount, playerCount } = room, { beat, lostUntil, now, put, refresh } = state;
  const router = useRouter(), frame = useAboveKeyboard(), lobby = phase === "LOBBY", finished = phase === "FINISHED", playing = !lobby && !finished;
  const [step, setStep] = useState<Step>(lobby && name !== null && !joined && !host ? "join" : null), [busy, setBusy] = useState(false), [picked, setPicked] = useState({ number: 0, value: "" }), [sent, setSent] = useState(0);
  const pick = picked.number === question?.number ? picked.value : "", answered = question !== null && (question.myAnswer !== null || sent === question.number), close = () => setStep(null), url = () => location.origin + quizRoomPath(id);

  // 푸는 중에 나갔다 돌아온 사람은 다시 함께하는 것으로 알려야 "모두 냈는지"를 볼 때 기다린다
  const back = useRef(joined && !host && playing);
  useEffect(() => {
    if (!back.current) return;
    back.current = false;
    void attempt(() => joinQuizRoom(id, null));
  }, [id]);

  async function act(action: () => Promise<QuizRoom>) {
    setBusy(true);
    const done = await attempt(async () => put(await action()));
    if (!done) await refresh();
    setBusy(false);
    return done;
  }
  async function submit() {
    if (!question || answered || busy || !pick.trim()) return;
    setBusy(true);
    if (await attempt(() => answerQuiz(id, question.number, pick.trim()))) setSent(question.number);
    await refresh();
    setBusy(false);
  }
  async function leave() {
    setBusy(true);
    if (await attempt(state.leave)) router.replace(QUIZZES);
    else setBusy(false);
  }

  if (host && lostUntil !== null) return (
    <div className={s.room} data-full="" data-own-bar="">
      <Gone icon="alert" title="연결이 끊겼어요" action={<Button variant="danger" onClick={() => void refresh()}>다시 잇기</Button>}>다시 잇고 있어요. <Wait until={lostUntil} now={now} /> 안에 이어지면 그대로 진행할 수 있어요.</Gone>
    </div>
  );
  const early = finished ? stoppedText(room.finishReason) : "";
  if (finished && !completedCount) return (
    <Gone icon="flag" title="퀴즈를 마쳤어요" action={host ? <Button variant="danger" disabled={busy} onClick={() => void act(() => playQuizAgain(id))}>한 번 더 풀기</Button> : <Link href={QUIZZES} className={`${ui.btn} ${ui.danger}`}>퀴즈로 가기</Link>}>{early}. 정답까지 본 문제가 있으면 순위가 나와요.</Gone>
  );

  const rule = room.nicknameAllowed ? "별명으로도 함께할 수 있어요" : "실명으로 함께해요", order = question ? `${question.number}번 문제 · 전체 ${questionCount}문제` : "", last = question?.number === questionCount;
  const mineAt = ranking?.findIndex((it) => it.mine) ?? -1, mine = ranking?.[mineAt], count = `${beat?.playerCount ?? playerCount}명 중 ${beat?.answeredCount ?? 0}명이 답을 냈어요`;
  const about = lobby ? (host ? `${room.quizTitle} · ${questionCount}문제 · ${rule} · ${room.hostPlays ? "나도 풀어요" : "나는 진행만 해요"}` : `${playerCount}명이 들어왔어요 · ${rule}`)
    : finished ? (completedCount < questionCount ? `${completedCount}문제까지 풀었어요` : `${questionCount}문제를 다 풀었어요`) : host ? `${order} · ${kindName(question!.kind)}` : order;
  const watching = joined || host || finished ? null : <p className={s.strip} role="status"><Icon name="eye" size={20} /><span>{!lobby ? "이미 시작해서 구경하고 있어요. 다음 방에서 함께 풀 수 있어요" : name !== null ? "구경하고 있어요. 이름을 정하면 함께할 수 있어요" : "구경하고 있어요. 로그인하면 함께할 수 있어요"}</span></p>;
  const deadline = beat?.hostDeadline, trouble = lostUntil !== null ? <p className={s.strip} role="status"><Icon name="alert" size={20} /><span>연결이 끊겼어요. 다시 잇고 있어요</span></p>
    : deadline && !host && !finished ? <p className={s.strip} role="status"><Icon name="alert" size={20} /><span>방장을 기다리고 있어요. <Wait until={deadline} now={now} /> 안에 돌아오지 않으면 {lobby ? "방이 닫혀요" : "지금까지의 순위로 마쳐요"}</span></p> : null;
  const send = <button type="button" onClick={() => setStep("send")}>{finished ? "채팅방에 결과 남기기" : "채팅방에 보내기"}</button>;
  const shareRoom = <button type="button" onClick={() => void share(url(), "지금은 공유하지 못했어요. 잠시 뒤 다시 시도해 주세요.", `세종캠퍼스에서 함께 퀴즈를 풀어요. ${room.name}`)}>다른 앱으로 공유하기</button>;
  const people = <ul className={s.people}>{room.players?.map((it) => <li key={it.id} data-mine={it.mine ? "" : undefined}><Name of={it} />{it.host ? <small>방장</small> : null}{it.mine ? <span className={s.hidden}>(나)</span> : null}</li>)}</ul>;
  const player = joined ? { value: pick, sent: answered, onChange: (value: string) => setPicked({ number: question!.number, value }), onSubmit: () => void submit() } : undefined;
  const submitButton = <Button variant="main" disabled={busy || !pick.trim()} onClick={() => void submit()}>제출하기</Button>;

  let body: ReactNode, foot: ReactNode;
  if (lobby && host) {
    const alone = playerCount <= (room.hostPlays ? 1 : 0);
    body = (
      <div className={s.lobby}>
        <div className={s.qr}><QrCode path={quizRoomPath(id)} label="방으로 들어오는 QR" /><p className={s.note}>카메라로 찍으면 바로 들어와요</p></div>
        <div className={s.code}><p>방 코드</p><strong>{room.code}</strong><div className={s.chips}>{shareRoom}<button type="button" onClick={() => void copyLink(url())}>링크 복사하기</button>{send}</div></div>
        <section><h2>{playerCount}명이 들어왔어요 <small>100명까지</small></h2>{people}</section>
      </div>
    );
    foot = <div className={s.start}><p>{alone ? "한 명이라도 들어오면 시작할 수 있어요" : "시작하면 새로 들어올 수 없어요"}</p><Button variant="main" disabled={busy || alone} onClick={() => void act(() => goNextQuiz(id, 0))}>퀴즈 시작하기</Button></div>;
  } else if (lobby) {
    body = <><h1 className={s.title}>{room.quizTitle}</h1><p className={s.sub}>{questionCount}문제를 한 문제씩 함께 풀어요</p><section><h2>함께하는 사람</h2>{people}</section></>;
    foot = joined ? <p role="status">방장이 시작하면 첫 문제가 나와요</p> : name === null ? <Link href="/login" className={`${ui.btn} ${ui.main}`}>로그인하고 함께하기</Link> : <Button variant="main" onClick={() => setStep("join")}>함께하기</Button>;
  } else if (phase === "READY") {
    body = <div className={s.ready} role="status"><p>{question!.number}번 문제가 곧 나와요</p><Ready until={question!.startsAt} now={now} /><small>{kindName(question!.kind)} · {question!.seconds}초</small></div>;
  } else if (phase === "QUESTION") {
    body = (
      <>
        <Timer seconds={question!.seconds} until={question!.endsAt} now={now} />
        <div className={s.question} data-kind={question!.kind}>
          <p className={s.order}>{order} · {kindName(question!.kind)}</p>
          <h1>{question!.text}</h1>
          {question!.imageUrl ? <Photo key={question!.number} src={quizImageUrl(question!.imageUrl)} /> : null}
          <div><Answers question={question!} pick={player} /></div>
        </div>
      </>
    );
    foot = host ? <><p>{count}</p>{joined && answered ? <b role="status">제출했어요</b> : null}<div><Button disabled={busy} onClick={() => void act(() => stopQuizQuestion(id, question!.number))}>지금 마감하기</Button>{joined && !answered ? submitButton : null}</div></>
      : !joined ? null : answered ? <p role="status"><b>제출했어요.</b> 모두 내면 정답이 나와요</p> : submitButton;
  } else if (phase === "REVEAL") {
    const { myCorrect, myAnswer, myMillis } = reveal!, from = Math.max(0, Math.min(mineAt - 1, ranking!.length - NEAR_RANKS));
    const verdict = myCorrect ? "맞혔어요" : myAnswer !== null ? "아쉬워요" : host ? "제출한 답이 없어요" : "시간이 끝났어요";
    body = (
      <div className={s.reveal}>
        <section>
          {joined && !host ? <><p className={s.verdict} data-right={myCorrect ? "" : undefined} role="status">{verdict}</p><p className={s.sub}>{myCorrect ? `${secondsText(myMillis!)} 만에 풀었어요` : myAnswer !== null ? "정답과 해설을 확인해 보세요" : pick.trim() ? "고른 답은 ‘제출하기’를 눌러야 낼 수 있어요" : "다음 문제는 시간 안에 답을 내 보세요"}</p></> : null}
          <p className={s.order}>{order}</p>
          <h1>{reveal!.text}</h1>
          {reveal!.imageUrl ? <Photo key={reveal!.number} src={quizImageUrl(reveal!.imageUrl)} /> : null}
          <Outcome question={reveal!} counts={reveal!.counts!} />
        </section>
        <section className={s.rankSide}><h2>{joined && !host && mine ? `지금 ${mine.rank}위예요` : "지금 순위"}</h2><Ranks changes={reveal!.number > 1} ranks={host ? ranking!.slice(0, HOST_RANKS) : joined ? ranking!.slice(from, from + NEAR_RANKS) : ranking!.slice(0, NEAR_RANKS)} /></section>
        <Explanation text={reveal!.explanation} />
      </div>
    );
    const total = <p>{playerCount}명 중 {reveal!.counts!.correct}명이 맞혔어요</p>;
    foot = host ? <>{total}{joined && mine ? <b data-right={myCorrect ? "" : undefined}>{verdict} · 지금 {mine.rank}위예요</b> : null}<div><Button variant="main" disabled={busy} onClick={() => void act(() => goNextQuiz(id, reveal!.number))}>{last ? "마지막 순위 보기" : "다음 문제로"}</Button></div></>
      : <p role="status">{last ? "방장이 넘기면 마지막 순위가 나와요" : "방장이 넘기면 다음 문제가 나와요"}</p>;
  } else if (host) {
    body = (
      <div className={s.final}>
        <section><h1 className={s.title}>마지막 순위예요</h1><p className={s.sub}>{room.finishReason === "HOST_LOST" ? `3분이 지나 ${completedCount}문제까지의 순위로 마쳤어요` : early ? `${completedCount}문제까지 풀고 마쳤어요` : `${playerCount}명이 ${questionCount}문제를 함께 풀었어요`}</p><Podium ranks={ranking!} /></section>
        {ranking!.length > 3 ? <section><Ranks ranks={ranking!.slice(3, FINAL_RANKS)} /></section> : null}
      </div>
    );
    foot = <><p /><div><Link href={quizResultPath(id, room.round)} className={ui.btn}>문제마다 결과 보기</Link><Button className={s.wide} onClick={() => setStep("send")}>채팅방에 결과 남기기</Button><Button variant="main" disabled={busy} onClick={() => void act(() => playQuizAgain(id))}>한 번 더 풀기</Button></div></>;
  } else {
    body = (
      <>
        {early ? <p className={s.strip} role="status"><Icon name="alert" size={20} /><span>{early}. 지금까지의 순위예요</span></p> : null}
        {joined && mine ? <div className={s.myRank}><p>{mine.name} 님은</p><strong>{mine.rank}위</strong><p>{playerCount}명 가운데 {mine.correctCount}문제를 맞혔어요</p></div> : <h1 className={s.title}>마지막 순위예요</h1>}
        <Podium ranks={ranking!} />
        <section><h2>{joined ? "내가 낸 답" : "나온 문제"}</h2>
          <ul className={s.recap}>{room.results!.map((it) => <li key={it.number} data-right={it.myCorrect ? "" : undefined}><Icon name={!joined ? "list" : it.myCorrect ? "check" : "no"} /><span>{it.text}<small>정답 {sayAnswers(it)}{!joined || it.myCorrect ? "" : it.myAnswer !== null ? ` · 내 답 ${sayAnswer(it, it.myAnswer)}` : " · 답을 내지 않았어요"}</small></span></li>)}</ul>
        </section>
      </>
    );
    foot = joined ? <div><Button onClick={() => setStep("send")}>결과 남기기</Button><Link href={quizResultPath(id, room.round)} className={`${ui.btn} ${ui.main}`}>해설 다시 보기</Link></div> : <Link href={QUIZZES} className={`${ui.btn} ${ui.main}`}>퀴즈로 가기</Link>;
  }

  const exits = (host && !finished) || (joined && !finished);
  return (
    <div ref={frame} className={s.room} data-host={host ? "" : undefined} data-full={lobby || (finished && !host) ? undefined : ""} data-own-bar="">
      <header className={s.bar}>
        <button type="button" className={s.icon} aria-label="뒤로" onClick={() => (exits ? setStep("leave") : router.push(QUIZZES))}><Icon name="left" /></button>
        <p><b>{room.name}</b><small>{about}</small></p>
        {playing ? <span className={s.crowd}>{playerCount}명이 함께 풀어요</span> : null}
        <button type="button" className={s.icon} aria-label="방 더 보기" onClick={() => setStep("menu")}><Icon name="more" /></button>
      </header>
      <div className={s.body} data-phase={phase}><div>{watching}{trouble}{body}</div></div>
      {foot ? <footer className={s.foot}>{foot}</footer> : null}

      {step === "menu" ? (
        <Sheet key="menu" title="무엇을 할까요?" onClose={close}>
          {lobby ? shareRoom : null}
          {joined || host ? send : null}
          {host ? null : <button type="button" onClick={() => (name === null ? router.push("/login") : setStep("report"))}>신고하기</button>}
          {host && !finished ? <><button type="button" onClick={() => setStep("leave")}><span>잠깐 나가기<small>3분 안에 돌아오면 이어서 할 수 있어요</small></span></button><button type="button" onClick={() => setStep("end")}><span>퀴즈 마치기<small>{lobby ? "방을 닫아요" : "지금까지의 순위를 보여 줘요"}</small></span></button></>
            : joined && !finished ? <button type="button" onClick={() => setStep("leave")}>방에서 나가기</button> : null}
        </Sheet>
      ) : null}
      {step === "join" && name !== null && !joined && !host && lobby ? <JoinSheet room={room} name={name} onJoined={(next) => { put(next); close(); }} onClose={close} /> : null}
      {step === "send" ? <ChatSheet result={finished} send={(to) => shareQuizRoom(id, { ...to, result: finished })} onClose={close} /> : null}
      {step === "report" ? <Sheet key="report" title="무엇을 신고할까요?" onClose={close}><button type="button" onClick={() => setStep("reportQuiz")}>문제나 사진</button><button type="button" onClick={() => setStep("reportRoom")}>방 이름이나 사람 이름</button></Sheet> : null}
      {step === "reportQuiz" || step === "reportRoom" ? <ReportSheet send={(reason) => reportQuizRoom(id, step === "reportQuiz", reason)} onClose={close} /> : null}
      <Dialog open={step === "leave"} onClose={close} title={host ? "잠깐 나갈까요?" : "방에서 나갈까요?"} actions={<><Button onClick={close}>닫기</Button><Button variant="danger" disabled={busy} onClick={() => void leave()}>나가기</Button></>}>
        {host ? `3분 안에 돌아오면 이어서 할 수 있어요. 3분이 지나면 ${lobby ? "방이 닫혀요" : "지금까지의 순위로 마쳐요"}.` : lobby ? "시작하기 전에는 다시 들어올 수 있어요." : "이미 낸 답은 그대로 남아요. 퀴즈가 끝나기 전에 돌아오면 이어서 풀 수 있어요."}
      </Dialog>
      <Dialog open={step === "end"} onClose={close} title="퀴즈를 마칠까요?" actions={<><Button onClick={close}>닫기</Button><Button variant="danger" disabled={busy} onClick={() => void act(() => endQuiz(id)).then(close)}>마치기</Button></>}>
        {lobby ? "방을 닫고, 들어온 사람에게 알려요." : "지금까지의 순위를 모두에게 보여 줘요."}
      </Dialog>
    </div>
  );
}
