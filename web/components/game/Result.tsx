import type { GameResult, GameType } from "@/lib/api";
import s from "./game.module.css";

/** 나온 결과. number는 같이 하는 방에서 몇 번째로 돌린 것인지다 */
export function Result({ game, result, number }: { game: GameType; result: GameResult | null; number?: number }) {
  return (
    <div className={s.result} role="status">
      {result ? (
        <>
          {number && number > 1 ? <em>{number}번째 결과</em> : <p>{game === "LUNCH" ? "오늘은 이거 어때요?" : "결과가 나왔어요"}</p>}
          <strong>{game === "LADDER" ? `${result.title}, ${result.detail}` : result.title}</strong>
          {game === "LUNCH" ? <p>{result.detail}</p> : null}
          {result.ladder ? <span className={s.hidden}>{result.ladder.names.map((name, i) => `${name}: ${result.ladder!.outcomes[result.ladder!.ends[i]]}`).join(", ")}</span> : null}
        </>
      ) : null}
    </div>
  );
}
