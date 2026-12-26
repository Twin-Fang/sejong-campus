import { won } from "@/lib/market";
import { shareOf } from "@/lib/gather";
import s from "./gather.module.css";

/** 두 명부터 정원까지 한 사람 몫. now는 강조할 인원이다 */
export function Shares({ fare, capacity, now }: { fare: number; capacity: number; now?: number }) {
  return (
    <dl className={s.shares}>
      {Array.from({ length: capacity - 1 }, (_, i) => i + 2).map((people) => (
        <div key={people} data-on={people === now ? "" : undefined}><dt>{people}명이 타면</dt><dd>{won(shareOf(fare, people))}</dd></div>
      ))}
    </dl>
  );
}
export const FareNote = () => <p className={s.sub}>실제 요금은 달라질 수 있어요. 앱에서 돈을 주고받지 않아요.</p>;
