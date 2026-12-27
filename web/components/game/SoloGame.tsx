"use client";

import Link from "next/link";
import { useCallback, useState } from "react";
import { BackLink } from "@/components/BackLink";
import { Button } from "@/components/Button";
import { Sheet } from "@/components/community/Sheet";
import { Icon } from "@/components/Icon";
import { getGames, type GameResult, type GameType } from "@/lib/api";
import { candidatesOf, dealLadder, dealLunch, dealWheel, GAME_INFO, GAME_TYPES, GAMES, getSolo, isUsable, MIN_CHOICES, setSolo, type SoloSetup } from "@/lib/game";
import { toastError } from "@/lib/toast";
import { useGameFoods } from "@/lib/useGameFoods";
import { useLoad } from "@/lib/useLoad";
import { FoodPicker, LadderEditor, LunchEditor, WheelEditor } from "./Editors";
import { Resting } from "./Resting";
import { Result } from "./Result";
import { saveResult } from "./saveImage";
import { SoundButton } from "./SoundButton";
import { Stage } from "./Stage";
import s from "./game.module.css";

/** 혼자 하는 게임. 적은 것과 결과를 서버에 보내지 않는다. 넓은 화면에서는 옆에서 바로 고치고, 휴대폰에서는 고치는 창을 연다 */
export function SoloGame({ game }: { game: GameType }) {
  const info = GAME_INFO[game], [setup, setSetup] = useState(getSolo), [result, setResult] = useState<GameResult | null>(null), [moving, setMoving] = useState<{ elapsed: () => number } | null>(null);
  const [preparing, setPreparing] = useState(false), [editing, setEditing] = useState<"items" | "foods" | null>(null), [open, setOpen] = useState(false);
  const games = useLoad(getGames).value, menu = useGameFoods(setup.lunch.cafeteria, game === "LUNCH"), finish = useCallback(() => setMoving(null), []);
  const { lunch, names, ladder, wheel } = setup, foods = candidatesOf(menu.groups ?? [], lunch), busy = preparing || moving !== null;
  const ready = game === "LUNCH" ? foods.length >= MIN_CHOICES : isUsable(game === "WHEEL" ? wheel.items.map((it) => it.name) : [...names, ...ladder.outcomes]);
  /** 고른 것이 바뀌면 앞의 결과를 치운다 */
  function change(next: Partial<SoloSetup>) {
    const changed = { ...setup, ...next };
    setSetup(changed);
    setSolo(changed);
    setResult(null);
    setMoving(null);
  }
  async function run() {
    if (game === "LUNCH") {
      // 숨긴 음식이 나오지 않게 지금의 목록에서 고른다
      setPreparing(true);
      const latest = candidatesOf((await menu.refresh()) ?? menu.groups ?? [], lunch);
      setPreparing(false);
      if (latest.length < MIN_CHOICES) return toastError("고를 음식을 두 가지 이상 남겨 주세요.");
      setResult(dealLunch(latest));
    } else setResult(game === "WHEEL" ? dealWheel(wheel.items.map((it) => ({ ...it, name: it.name.trim() }))) : dealLadder(names.map((it) => it.trim()), ladder.outcomes.map((it) => it.trim())));
    const started = performance.now();
    setMoving({ elapsed: () => performance.now() - started });
  }
  if (games?.some((it) => it.game === game && !it.enabled)) return <Resting game={game} />;
  const editor = game === "WHEEL" ? <WheelEditor items={wheel.items} onChange={(items) => change({ wheel: { ...wheel, items } })} />
    : <LadderEditor names={names} outcomes={ladder.outcomes} onChange={(people, outcomes) => change({ names: people, ladder: { outcomes } })} />;
  const openFoods = () => (matchMedia("(max-width: 760px)").matches ? setEditing("foods") : setOpen(!open));
  return (
    <div className={s.page}>
      <div className={s.head}><BackLink className={s.back} home={GAMES} label="미니게임" /><SoundButton /></div>
      <h1 className={s.title}>{info.name}</h1>
      <nav className={s.tabs} aria-label="게임 고르기">{GAME_TYPES.map((it) => <Link key={it} href={GAME_INFO[it].path} replace aria-current={it === game ? "page" : undefined}>{GAME_INFO[it].name}</Link>)}</nav>
      <div className={s.play}>
        <section className={s.board}>
          <Stage game={game} result={result} moving={moving} onDone={finish} idle={{ foods, names: names.map((it, i) => it.trim() || `${i + 1}번째`), items: wheel.items }} />
          <Result game={game} result={moving ? null : result} />
        </section>
        <section className={s.side}>
          {game === "LUNCH" ? (
            <>
              <h2 className={s.wide}>어디에서 고를까요?</h2>
              <LunchEditor lunch={lunch} menu={menu} opened={open} onChange={(next) => change({ lunch: next })} onOpen={openFoods} />
              {open ? <div className={`${s.wide} ${s.foods}`}><FoodPicker lunch={lunch} menu={menu} onChange={(next) => change({ lunch: next })} /></div> : null}
            </>
          ) : (
            <>
              <div className={s.wide}><h2>{game === "WHEEL" ? "무엇을 돌릴까요?" : "누가 탈까요?"}</h2>{editor}</div>
              <button type="button" className={`${s.row} ${s.narrow}`} onClick={() => setEditing("items")}>
                <Icon name={game === "WHEEL" ? "list" : "people"} /><span>{game === "WHEEL" ? "항목 고치기" : "사람과 결과 고치기"}<small>{game === "WHEEL" ? wheel.items.map((it) => it.name).join(", ") : `${names.length}명 · ${[...new Set(ladder.outcomes)].join(", ")}`}</small></span><Icon name="next" size={20} />
              </button>
            </>
          )}
          {result && !moving ? <button type="button" className={s.row} onClick={() => saveResult(game, result)}><Icon name="inbox" /><span>결과를 이미지로 저장하기</span><Icon name="next" size={20} /></button> : null}
          <Link href={`${GAMES}/new?game=${game}`} className={s.row}><Icon name="people" /><span>같이 하기<small>친구를 불러 모두의 화면에서 함께 봐요</small></span><Icon name="next" size={20} /></Link>
          <p className={s.hint}>여기서 나온 결과는 서버에 남지 않아요.</p>
        </section>
        <div className={s.dock}><Button variant="main" disabled={busy || !ready} onClick={() => void run()}>{busy ? "고르고 있어요" : result ? info.again : info.run}</Button></div>
      </div>
      {editing === "items" ? <Sheet title={game === "WHEEL" ? "무엇을 돌릴까요?" : "누가 탈까요?"} className={s.sheet} onClose={() => setEditing(null)} form={editor} action={<Button variant="danger" className={s.done} disabled={!ready} onClick={() => setEditing(null)}>다 고쳤어요</Button>} /> : null}
      {editing === "foods" ? <Sheet title="음식 하나씩 빼기" className={s.sheet} onClose={() => setEditing(null)} form={<FoodPicker lunch={lunch} menu={menu} onChange={(next) => change({ lunch: next })} />} action={<Button variant="danger" className={s.done} disabled={!ready} onClick={() => setEditing(null)}>{ready ? `${foods.length}가지에서 고르기` : "두 가지는 남겨 주세요"}</Button>} /> : null}
    </div>
  );
}
