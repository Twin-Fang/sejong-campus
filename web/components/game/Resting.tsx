import Link from "next/link";
import { StateScreen } from "@/components/state/StateScreen";
import ui from "@/components/ui.module.css";
import { GAME_INFO, GAMES } from "@/lib/game";
import type { GameType } from "@/lib/api";

/** 받침이 있으면 "은", 없으면 "는" */
const topic = (word: string) => ((word.charCodeAt(word.length - 1) - 44032) % 28 > 0 ? "은" : "는");

/** 꺼 둔 게임을 주소로 열었을 때 */
export function Resting({ game }: { game: GameType }) {
  return <StateScreen tabs art="gone" title={`${GAME_INFO[game].name}${topic(GAME_INFO[game].name)} 잠시 쉬고 있어요`} desc="다시 열리면 할 수 있어요. 다른 게임을 해 보세요." main={<Link href={GAMES} className={`${ui.btn} ${ui.main}`}>다른 게임 하러 가기</Link>} />;
}
