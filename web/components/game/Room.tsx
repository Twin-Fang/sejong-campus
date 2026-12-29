"use client";

import Link from "next/link";
import { useRouter } from "next/navigation";
import { useState } from "react";
import { BackLink } from "@/components/BackLink";
import { Button } from "@/components/Button";
import { Sheet } from "@/components/community/Sheet";
import { Dialog } from "@/components/Dialog";
import { Icon } from "@/components/Icon";
import { Skeleton, Waiting } from "@/components/Skeleton";
import { LoadFailed } from "@/components/state/AppStates";
import ui from "@/components/ui.module.css";
import { ApiError, changeGameSetup, leaveGameRoom, reportGameRoom, shareGame, spinGame, type GameRoom, type GameType } from "@/lib/api";
import { attempt, reasonOf } from "@/lib/community";
import { candidatesOf, GAME_INFO, GAME_TYPES, GAMES, MIN_CHOICES, resultLine } from "@/lib/game";
import { useMaybeMe } from "@/lib/me";
import { toast, toastError } from "@/lib/toast";
import { useGameFoods } from "@/lib/useGameFoods";
import { useGameRoom } from "@/lib/useGameRoom";
import { ChatSheet, InviteCard, InviteSheet, JoinSheet, ReportSheet, SetupSheet } from "./RoomSheets";
import { Result } from "./Result";
import { saveResult } from "./saveImage";
import { SoundButton } from "./SoundButton";
import { Stage } from "./Stage";
import s from "./game.module.css";

type Step = "menu" | "invite" | "join" | "report" | "setup" | "leave" | "send" | "result" | null;

/** 닫혔거나 사라진 방. 까닭은 방장에게만 온다 */
function Closed({ reason }: { reason?: string | null }) {
  return (
    <div className={s.closed}>
      <span><Icon name="lock" size={40} /></span>
      <h1>닫힌 방이에요</h1>
      <p>{reason ? `까닭: ${reason}` : "이 방은 더 이용할 수 없어요. 새 방을 만들어 보세요."}</p>
      <Link href={GAMES} className={`${ui.btn} ${ui.main}`}>다른 게임 하러 가기</Link>
    </div>
  );
}

/** 같이 하는 방. 로그인하지 않았거나 들어오지 않았으면 구경한다 */
export function Room({ id }: { id: string }) {
  const me = useMaybeMe(), state = useGameRoom(id, me !== null), { room, failure } = state;
  if (!room && failure) return failure instanceof ApiError && [400, 404].includes(failure.status) ? <Closed /> : <LoadFailed title="방을 불러오지 못했어요" desc={reasonOf(failure)} />;
  if (failure instanceof ApiError && failure.status === 404) return <Closed />;
  if (!room) return <div className={s.page}><Waiting><h1 className={s.title}><Skeleton w="8em" /></h1><Skeleton w="100%" h="300px" radius="16" /></Waiting></div>;
  if (room.closed) return <Closed reason={room.closeReason} />;
  return <Playing room={room} state={state} name={me?.name ?? null} />;
}

function Playing({ room, state, name }: { room: Extract<GameRoom, { closed: false }>; state: ReturnType<typeof useGameRoom>; /** 로그인하지 않았으면 null */ name: string | null }) {
  const { id, game, host, joined, participants, setup, spin } = room, { moving, waiting, shown, lost, watcherCount, refresh, put, finish } = state;
  const router = useRouter(), info = GAME_INFO[game], [step, setStep] = useState<Step>(name !== null && !joined ? "join" : null), [busy, setBusy] = useState(false);
  const menu = useGameFoods(setup.lunch.cafeteria, game === "LUNCH"), foods = candidatesOf(menu.groups ?? [], setup.lunch), names = participants.map((it) => it.name);
  const items = setup.wheel.people ? names.map((it) => ({ name: it, weight: 1 })) : setup.wheel.items, turning = waiting || moving !== null, result = !turning && spin?.result ? spin.result : null;
  const short = game === "LUNCH" ? menu.groups !== null && foods.length < MIN_CHOICES ? "고를 음식을 두 가지 이상 남겨 주세요." : "" : (game === "LADDER" ? names : items).length < MIN_CHOICES ? "두 명부터 할 수 있어요. 친구를 불러 보세요." : "";
  const history = room.history.filter((it) => it.number <= shown), close = () => setStep(null);
  async function act(action: () => Promise<unknown>) {
    setBusy(true);
    const done = await attempt(action);
    await refresh();
    setBusy(false);
    return done;
  }
  const change = (next: GameType, wheel = setup.wheel) => void act(() => changeGameSetup(id, next, { ...setup, wheel }));
  // 결과는 서버가 정한다. 여러 번 눌려도 화면에 보이던 횟수를 함께 보내 한 번만 돌아간다
  async function run() {
    setBusy(true);
    try { put(await spinGame(id, room.spinCount)); } catch (err) { toastError(reasonOf(err)); void refresh(); }
    setBusy(false);
  }
  async function leave() {
    if (!(await act(() => leaveGameRoom(id)))) return;
    toast("방에서 나왔어요", "undone");
    router.replace(GAMES);
  }
  const report = () => (name === null ? router.push("/login") : setStep("report"));
  return (
    <div className={s.page}>
      <div className={s.head}>
        <BackLink className={s.back} home={GAMES} label="미니게임" />
        <SoundButton />
        {joined ? <button type="button" className={`${s.icon} ${s.narrow}`} aria-label="친구 부르기" onClick={() => setStep("invite")}><Icon name="plus" /></button> : null}
        <button type="button" className={s.icon} aria-label="방 더 보기" onClick={() => setStep("menu")}><Icon name="more" /></button>
      </div>
      <h1 className={s.title}>{room.name}</h1>
      <p className={s.count2}>{participants.length}명이 함께해요{watcherCount ? ` · ${watcherCount}명이 구경해요` : ""}</p>
      {lost ? <p className={s.watching} role="status"><Icon name="alert" size={20} />연결이 끊겼어요. 다시 잇고 있어요</p>
        : joined ? null : <p className={s.watching}><Icon name="eye" size={20} />{name === null ? "구경하고 있어요. 로그인하면 함께할 수 있어요" : "구경하고 있어요. 이름을 적으면 함께할 수 있어요"}</p>}
      {host ? <div className={s.switch} role="group" aria-label="게임 고르기">{GAME_TYPES.map((it) => <button key={it} type="button" aria-pressed={it === game} disabled={turning || busy} onClick={() => { if (it !== game) change(it); }}><span className={s.wide}>{GAME_INFO[it].name}</span><span className={s.narrow}>{GAME_INFO[it].short}</span></button>)}</div> : null}
      <div className={s.play}>
        <section className={s.board}>
          <Stage key={game} game={game} result={spin?.result ?? null} moving={moving} onDone={finish} idle={{ foods, names, items }} />
          <Result game={game} result={result} number={spin?.number} />
        </section>
        <section className={s.side}>
          {joined ? <div className={s.wide}><InviteCard room={room} /></div> : null}
          {host && !turning ? (
            <>
              {game === "WHEEL" ? (
                <button type="button" className={s.row} disabled={busy} onClick={() => (setup.wheel.people && !setup.wheel.items.length ? setStep("setup") : change(game, { ...setup.wheel, people: !setup.wheel.people }))}>
                  <Icon name="people" /><span>{setup.wheel.people ? "방에 있는 사람으로 돌려요" : "적은 항목으로 돌려요"}<small>{setup.wheel.people ? "누르면 항목을 적어 돌릴 수 있어요" : "누르면 사람으로 바꿀 수 있어요"}</small></span><Icon name="next" size={20} />
                </button>
              ) : null}
              {game === "WHEEL" && setup.wheel.people ? null : (
                <button type="button" className={s.row} onClick={() => setStep("setup")}>
                  <Icon name={game === "LUNCH" ? "meal" : "list"} /><span>{game === "LUNCH" ? "메뉴 고르기" : game === "WHEEL" ? "항목 고치기" : "결과 고치기"}<small>{game === "LUNCH" ? `${setup.lunch.cafeteria ? "오늘의 교내 식당" : "음식 종류"}${menu.groups ? ` · ${foods.length}가지` : ""}` : game === "WHEEL" ? items.map((it) => it.name).join(", ") : [...new Set(setup.ladder.outcomes.slice(0, Math.max(names.length, 1)))].join(", ")}</small></span><Icon name="next" size={20} />
                </button>
              )}
            </>
          ) : null}
          {joined && result && spin ? (
            <>
              <button type="button" className={s.row} onClick={() => setStep("result")}><Icon name="talk" /><span>채팅방에 결과 남기기</span><Icon name="next" size={20} /></button>
              <button type="button" className={s.row} onClick={() => saveResult(game, result, { name: room.name, number: spin.number })}><Icon name="inbox" /><span>결과를 이미지로 저장하기</span><Icon name="next" size={20} /></button>
            </>
          ) : null}
          <h2>함께하는 사람</h2>
          <ul className={s.people}>{participants.map((it) => <li key={it.id} data-mine={it.mine ? "" : undefined}>{it.name}{it.host ? <small>방장</small> : null}{it.mine ? <span className={s.hidden}>(나)</span> : null}</li>)}</ul>
          {history.length ? <><h2>지금까지 나온 결과</h2><ol className={s.history}>{history.map((it) => <li key={it.number}><small>{it.number}번째</small><b>{resultLine(it)}</b><small>{GAME_INFO[it.game].name}</small></li>)}</ol></> : null}
        </section>
        <div className={s.dock}>
          {host ? (
            <>
              {short && !turning ? <p className={s.hint}>{short}</p> : null}
              <Button variant="main" disabled={busy || turning || short !== ""} onClick={() => void run()}>{turning ? "모두에게 보여 주고 있어요" : spin ? info.again : info.run}</Button>
            </>
          ) : joined ? <p className={s.wait} role="status">{turning ? "결과가 나오고 있어요" : `방장이 ${game === "LADDER" ? "타면" : "돌리면"} 여기에 함께 보여요`}</p>
            : name === null ? <Link href="/login" className={`${ui.btn} ${ui.main}`}>로그인하고 함께하기</Link>
            : <Button variant="main" onClick={() => setStep("join")}>함께하기</Button>}
        </div>
      </div>
      {step === "menu" ? (
        <Sheet key="menu" title="무엇을 할까요?" onClose={close}>
          {joined ? <button type="button" onClick={() => setStep("send")}>채팅방에 보내기</button> : null}
          <button type="button" onClick={report}><span>신고하기<small>확인하고 방을 닫을 수 있어요</small></span></button>
          {joined ? <button type="button" onClick={() => setStep("leave")}>방에서 나가기</button> : null}
        </Sheet>
      ) : null}
      {step === "invite" ? <InviteSheet room={room} onShare={() => setStep("send")} onClose={close} /> : null}
      {step === "join" && name !== null && !joined ? <JoinSheet room={room} name={name} onJoined={() => { close(); void refresh(); }} onClose={close} /> : null}
      {step === "report" ? <ReportSheet send={(reason) => reportGameRoom(id, reason)} onClose={close} /> : null}
      {step === "setup" && host ? <SetupSheet key={game} room={room} onSaved={() => { close(); void refresh(); }} onClose={close} /> : null}
      {step === "send" ? <ChatSheet key="send" result={false} send={(to) => shareGame(id, to)} onClose={close} /> : null}
      {step === "result" && spin ? <ChatSheet key="result" result send={(to) => shareGame(id, { ...to, number: spin.number })} onClose={close} /> : null}
      <Dialog open={step === "leave"} onClose={close} title="방에서 나갈까요?" actions={<><Button onClick={close}>닫기</Button><Button variant="danger" disabled={busy} onClick={() => void leave()}>나가기</Button></>}>
        {host ? "방장이 나가면 다음으로 먼저 들어온 사람이 방장이 돼요." : "코드나 링크로 언제든 다시 들어올 수 있어요."}
      </Dialog>
    </div>
  );
}
