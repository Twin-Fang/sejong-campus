import type { GameType } from "@/lib/api";
import { FoodArt } from "./FoodArt";
import s from "./game.module.css";

/** 게임마다의 그림. 처음 화면과 채팅방의 카드가 같이 쓴다 */
export function Figure({ game }: { game: GameType }) {
  return (
    <span className={s.figure} data-game={game} aria-hidden="true">
      {game === "LUNCH" ? <FoodArt food={{ art: "BIBIMBAP", imageUrl: null, tone: 0 }} />
        : game === "WHEEL" ? <><i /><svg viewBox="-1 -6 28 42"><path d="M13 33 2.5 12a11.5 11.5 0 1 1 21 0Z" fill="#c3002f" /></svg></>
        : <svg viewBox="0 0 160 150"><path d="M35 14v122M75 14v122M115 14v122M35 48h40M75 78h40M35 106h40" fill="none" stroke="#fff" strokeWidth="7" strokeLinecap="round" /><path d="M35 14v34h40v30h40v58" fill="none" stroke="#c3002f" strokeWidth="7" strokeLinecap="round" strokeLinejoin="round" /><circle cx="115" cy="136" r="9" fill="#c3002f" /></svg>}
    </span>
  );
}
