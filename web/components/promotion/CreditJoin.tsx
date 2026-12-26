"use client";

import Link from "next/link";
import { useState, type FormEvent } from "react";
import { Button } from "@/components/Button";
import { TextField } from "@/components/TextField";
import ui from "@/components/ui.module.css";
import { enterMissionCode, openMissionLink, type Promotion } from "@/lib/api";
import { atText } from "@/lib/event";
import { stageAt } from "@/lib/promotion";
import { toastError } from "@/lib/toast";
import { useMissionClaim } from "@/lib/useMissionClaim";
import { AlarmButton } from "./AlarmButton";
import { Step } from "./Join";
import s from "./promotion.module.css";

type Props = { promotion: Promotion; now: number; change: (action: () => Promise<unknown>) => Promise<boolean>; refresh: () => Promise<void> };

/** 크레딧 이벤트: 현장 코드를 넣거나 링크를 열고 크레딧을 받는다 */
export function CreditJoin({ promotion, now, change, refresh }: Props) {
  const { id, soldOut } = promotion, { state, method, url, amount } = promotion.credit!, stage = stageAt(promotion, now), { busy, claim } = useMissionClaim();
  const [code, setCode] = useState(""), [sending, setSending] = useState(false), done = state === "READY" || state === "CLAIMED", credit = `${amount.toLocaleString("ko-KR")} 크레딧`;
  async function submit(e: FormEvent) {
    e.preventDefault();
    if (!code.trim()) return toastError("코드를 적어 주세요.");
    setSending(true);
    await change(() => enterMissionCode(id, code.trim()));
    setSending(false);
  }
  return (
    <>
      <h2>참여 방법</h2>
      <ol className={s.steps}>
        <Step number={1} done={done} title={method === "CODE" ? "현장에서 받은 코드 넣기" : "링크 열어 보기"} note={done ? "했어요" : method === "CODE" ? "현장에서 코드를 받아 넣어요" : "새 창으로 열려요"} />
        <Step number={2} done={state === "CLAIMED"} title={`${credit} 받기`} note={state === "CLAIMED" ? "받았어요" : "먼저 받는 학생부터 줘요"} />
      </ol>
      <div className={s.act}>
        {state === "CLAIMED" ? <Link className={`${ui.btn} ${ui.main}`} href="/me#credit">크레딧 보러 가기</Link>
          : stage === "SOON" ? <><p><b>{atText(promotion.startsAt, now)}</b>에 열려요.</p><AlarmButton promotion={promotion} now={now} change={change} main /></>
          : stage === "ENDED" ? <p role="status">{soldOut ? "준비한 크레딧이 모두 나갔어요." : "끝난 이벤트예요."} 다른 이벤트를 찾아보세요.</p>
          : state === "READY" ? <Button variant="main" disabled={busy} onClick={(e) => void claim(id, e.currentTarget.getBoundingClientRect()).then(refresh)}>{credit} 받기</Button>
          : method === "LINK"
            // 새 창이 막히지 않게 a로 열고, 열었다는 것만 서버에 남긴다
            ? <a className={`${ui.btn} ${ui.main}`} href={url ?? undefined} target="_blank" rel="noopener noreferrer" onClick={() => void change(() => openMissionLink(id))}>링크 열기</a>
            : <form className={s.form} onSubmit={(e) => void submit(e)}><TextField label="현장에서 받은 코드" autoComplete="off" maxLength={20} value={code} onChange={(e) => setCode(e.target.value)} /><Button variant="main" type="submit" disabled={sending || !code.trim()}>코드 넣기</Button></form>}
      </div>
    </>
  );
}
