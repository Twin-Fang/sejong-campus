"use client";

import Link from "next/link";
import { useState, type ReactNode } from "react";
import { Button } from "@/components/Button";
import { Dialog } from "@/components/Dialog";
import { Icon } from "@/components/Icon";
import ui from "@/components/ui.module.css";
import { applyToPromotion, cancelPromotionEntry, type Promotion } from "@/lib/api";
import { atText } from "@/lib/event";
import { CONDITIONS, stageAt } from "@/lib/promotion";
import { toast } from "@/lib/toast";
import { AlarmButton } from "./AlarmButton";
import s from "./promotion.module.css";

type Props = { promotion: Promotion; now: number; change: (action: () => Promise<unknown>) => Promise<boolean> };

export const Step = ({ number, done, title, note, children }: { number: number; done?: boolean; title: string; note: string; children?: ReactNode }) => (
  <li data-done={done || undefined}><i>{done ? <Icon name="check" size={18} /> : number}</i><span><b>{title}</b><small>{note}</small></span>{children}</li>
);

/** 참여 조건. 다 했으면 그렇다고 말하고, 아니면 하러 가는 링크를 둔다 */
export function ConditionStep({ promotion: { condition, conditionMet, conditionSince }, now, number, closed }: { promotion: Promotion; now: number; number: number; closed: boolean }) {
  if (condition === "NONE") return null;
  const { label, href } = CONDITIONS[condition];
  return <Step number={number} done={conditionMet} title={label} note={conditionMet ? "했어요" : `${atText(conditionSince, now)}부터 한 것만 세요`}>{conditionMet || closed ? null : <Link className={ui.btn} href={href}>하러 가기</Link>}</Step>;
}

/** 추첨에 응모하기: 조건, 응모, 발표 */
export function Join({ promotion, now, change }: Props) {
  const { id, condition, conditionMet, mine, announceAt, stopped } = promotion, stage = stageAt(promotion, now), first = condition === "NONE" ? 1 : 2;
  const [busy, setBusy] = useState(false), [leaving, setLeaving] = useState(false), applied = mine?.appliedAt ?? null;
  async function send(action: () => Promise<unknown>, done: string, kind: "done" | "undone") {
    setBusy(true);
    if (await change(action)) toast(done, kind);
    setBusy(false);
    setLeaving(false);
  }
  return (
    <>
      <h2>참여 방법</h2>
      <ol className={s.steps}>
        <ConditionStep promotion={promotion} now={now} number={1} closed={stage !== "NOW"} />
        <Step number={first} done={applied !== null} title="응모하기" note={applied ? `${atText(applied, now)}에 응모했어요` : "한 사람이 한 번 할 수 있어요"} />
        <Step number={first + 1} title="결과 보기" note={`${atText(announceAt!, now)}에 알려 드려요`} />
      </ol>
      <div className={s.act}>
        {stopped ? <p>지금은 멈춘 이벤트예요. {applied ? "응모한 것은 그대로 남아 있어요." : "다른 이벤트를 찾아보세요."}</p>
          : stage === "SOON" ? <><p><b>{atText(promotion.startsAt, now)}</b>에 열려요.</p><AlarmButton promotion={promotion} now={now} change={change} main /></>
          : stage === "ENDED" ? <p role="status">응모가 끝났어요. {applied ? "결과가 나오면 알려 드릴게요." : `${atText(announceAt!, now)}에 결과를 볼 수 있어요.`}</p>
          : applied ? <Button variant="link" onClick={() => setLeaving(true)}>응모 취소하기</Button>
          : <Button variant="main" disabled={busy || !conditionMet} onClick={() => void send(() => applyToPromotion(id), "응모했어요", "done")}>{conditionMet ? "응모하기" : "조건을 채우면 응모할 수 있어요"}</Button>}
      </div>
      <Dialog open={leaving} onClose={() => setLeaving(false)} title="응모를 취소할까요?" actions={<><Button onClick={() => setLeaving(false)}>닫기</Button><Button variant="danger" disabled={busy} onClick={() => void send(() => cancelPromotionEntry(id), "응모를 취소했어요", "undone")}>응모 취소하기</Button></>}>
        추첨에서 빠져요. 끝나기 전에는 다시 응모할 수 있어요.
      </Dialog>
    </>
  );
}
