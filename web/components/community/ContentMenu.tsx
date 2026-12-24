"use client";

import { useState } from "react";
import { Button } from "@/components/Button";
import { Icon } from "@/components/Icon";
import { blockAuthor, deleteContent, reportContent, type CommunityTarget } from "@/lib/api";
import { attempt, REASONS } from "@/lib/community";
import { toast } from "@/lib/toast";
import { Sheet } from "./Sheet";
import s from "./community.module.css";

type Step = "menu" | "report" | "block" | "delete";

/** 글이나 댓글의 점 세 개. 내 것이면 고치기와 지우기, 남의 것이면 신고와 차단이 나온다. onGone은 지우거나 차단해서 더 볼 수 없을 때 부른다. 지우는 방법이 다르면 onDelete를, 함께 지우는 것이 댓글이 아니면 deleteDesc를 준다. */
export function ContentMenu({ target, mine, anonymous, onEdit, onGone, onDelete, deleteDesc }: { target: CommunityTarget; mine: boolean; anonymous: boolean; onEdit: () => void; onGone: () => void; onDelete?: () => Promise<unknown>; deleteDesc?: string }) {
  const [step, setStep] = useState<Step | null>(null), [busy, setBusy] = useState(false);
  const close = () => setStep(null), noun = target.kind === "posts" ? "글" : "댓글";
  async function run(action: () => Promise<unknown>, done: string, after?: () => void) {
    setBusy(true);
    const ok = await attempt(action);
    setBusy(false);
    close();
    if (ok) { toast(done); after?.(); }
  }
  return (
    <>
      <button type="button" className={s.iconButton} aria-label={`${noun} 더 보기`} onClick={() => setStep("menu")}><Icon name="more" size={20} /></button>
      {step === "menu" ? (
        <Sheet key="menu" title="무엇을 할까요?" onClose={close}>
          {mine ? <><button type="button" onClick={() => { close(); onEdit(); }}>고치기</button><button type="button" onClick={() => setStep("delete")}>지우기</button></>
            : <><button type="button" onClick={() => setStep("report")}>신고하기</button><button type="button" onClick={() => setStep("block")}>이 학생 차단하기</button></>}
        </Sheet>
      ) : null}
      {step === "report" ? (
        <Sheet key="report" title="왜 신고해요?" desc="누가 신고했는지는 다른 학생에게 알리지 않아요." onClose={close}>
          {REASONS.map((r) => <button key={r.value} type="button" disabled={busy} onClick={() => run(() => reportContent(target, r.value), "신고했어요. 확인할게요.")}>{r.label}</button>)}
        </Sheet>
      ) : null}
      {step === "block" ? (
        <Sheet key="block" title="이 학생을 차단할까요?" onClose={close}
          desc={`이 학생이 ${anonymous ? "익명으로 쓴" : "익명이 아닌 이름으로 쓴"} 글과 댓글이 보이지 않아요. 내 정보에서 언제든 풀 수 있어요.`}
          action={<Button variant="danger" disabled={busy} onClick={() => run(() => blockAuthor(target), "차단했어요", onGone)}>차단하기</Button>} />
      ) : null}
      {step === "delete" ? (
        <Sheet key="delete" title={`이 ${noun}을 지울까요?`} desc={deleteDesc ?? (target.kind === "posts" ? "글에 달린 댓글도 함께 지워요. 되돌릴 수 없어요." : "되돌릴 수 없어요.")} onClose={close}
          action={<Button variant="danger" disabled={busy} onClick={() => run(onDelete ?? (() => deleteContent(target)), `${noun}을 지웠어요`, onGone)}>지우기</Button>} />
      ) : null}
    </>
  );
}
