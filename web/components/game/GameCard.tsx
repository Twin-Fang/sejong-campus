import Link from "next/link";
import type { ChatGame } from "@/lib/api";
import { GAME_INFO, resultLine, roomPath } from "@/lib/game";
import { Figure } from "./Figure";
import s from "./game.module.css";

/** 채팅방에 보낸 미니게임. 방이면 들어가는 버튼을, 결과면 몇 번째로 돌린 것인지를 보인다 */
export function GameCard({ game: { roomId, game, name, number, title, detail } }: { game: ChatGame }) {
  return (
    <div className={s.card}>
      {number === null ? <span className={s.top} data-game={game}><Figure game={game} /></span> : null}
      <div>
        <small>{number === null ? "미니게임" : `${GAME_INFO[game].name} · ${number}번째 결과`}</small>
        <b>{number === null ? name : resultLine({ game, title: title!, detail })}</b>
        <small>{number === null ? "같이 돌려서 정해요" : `서버가 정했어요. 모두 ${number}번 ${game === "LADDER" ? "탔어요" : "돌렸어요"}`}</small>
        {number === null ? <Link href={roomPath(roomId)}>들어가기</Link> : null}
      </div>
    </div>
  );
}
