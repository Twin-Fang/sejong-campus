import Link from "next/link";
import { Button } from "@/components/Button";
import e from "@/components/event/event.module.css";
import ui from "@/components/ui.module.css";
import type { Promotion } from "@/lib/api";
import { leftText, people, shortAt } from "@/lib/event";
import { PROMOTIONS, stageAt } from "@/lib/promotion";
import { clock } from "@/lib/when";
import { AlarmButton } from "./AlarmButton";
import { ConditionStep } from "./Join";
import s from "./promotion.module.css";

type Props = { promotion: Promotion; now: number; pressing: boolean; problem: string; onPress: () => void; change: (action: () => Promise<unknown>) => Promise<boolean> };

/** 여는 때까지의 시계와 지금 받을 수 있는지. 행사 신청과 같은 모양이다 */
export function FirstComePanel({ promotion, now, pressing }: Pick<Props, "promotion" | "now" | "pressing">) {
  const { startsAt, stopped, soldOut, prizes, result } = promotion, stage = stageAt(promotion, now), total = prizes.reduce((sum, it) => sum + it.quantity, 0);
  if (stage === "SOON") {
    const left = leftText(Date.parse(startsAt) - now);
    return (
      <div className={e.panel}>
        <p>{shortAt(startsAt, now)}에 열려요</p>
        <p className={e.big} data-long={left.length > 8 || undefined} role="timer" aria-live="off">{left}</p>
        <p>시각은 서버에 맞췄어요. 로그인은 확인했으니 그대로 기다리면 돼요.</p>
      </div>
    );
  }
  if (stage === "NOW") {
    return (
      <div className={e.panel}>
        <span className={e.hidden} role="status">지금 받을 수 있어요</span>
        <p>지금 받을 수 있어요</p>
        <p className={e.big}>{people(total)}</p>
        <p>{pressing ? "순서를 확인하고 있어요." : "먼저 누른 순서로 정해요."}</p>
      </div>
    );
  }
  const at = result?.decidedAt;
  return (
    <div className={e.panel} role="status">
      {soldOut && total ? <p>{people(total)}이 {at ? `${clock(at)}:${String(new Date(at).getSeconds()).padStart(2, "0")}에 ` : ""}모두 받았어요</p> : null}
      <h2>{stopped ? "지금은 멈춘 이벤트예요" : soldOut ? "모두 나갔어요" : "끝난 이벤트예요"}</h2>
      <p>{soldOut ? "준비한 경품이 더 남지 않았어요. 다른 이벤트를 찾아보세요." : "다른 이벤트를 찾아보세요."}</p>
    </div>
  );
}

/** 받기 버튼. 여는 때가 되면 스스로 열린다. 누를 수 없을 때도 초점을 받아 키보드로 기다릴 수 있다 */
export function FirstComeDock({ promotion, now, pressing, problem, onPress, change }: Props) {
  const { condition, conditionMet, startsAt } = promotion, stage = stageAt(promotion, now), ready = stage === "NOW" && conditionMet && !pressing;
  if (stage === "ENDED") return <Link href={PROMOTIONS} className={`${ui.btn} ${e.btn}`}>다른 이벤트 보기</Link>;
  return (
    <>
      {condition === "NONE" ? null : <ol className={s.steps}><ConditionStep promotion={promotion} now={now} number={1} closed={false} /></ol>}
      {problem && !pressing ? <p className={e.problem} role="alert">{problem}</p> : null}
      <Button variant="main" className={e.apply} aria-disabled={!ready} aria-busy={pressing} onClick={() => { if (ready) onPress(); }}>
        {pressing ? "받고 있어요" : !conditionMet ? "조건을 채우면 받을 수 있어요" : stage === "SOON" ? `${shortAt(startsAt, now)}에 열려요` : "경품 받기"}
      </Button>
      <AlarmButton promotion={promotion} now={now} change={change} />
    </>
  );
}
