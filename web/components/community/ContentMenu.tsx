"use client";

import { useState, type CSSProperties, type ReactNode } from "react";
import { Button } from "@/components/Button";
import { Icon } from "@/components/Icon";
import { blockAuthor, deleteContent, reportContent, type CommunityTarget } from "@/lib/api";
import { attempt, REASONS } from "@/lib/community";
import { toast } from "@/lib/toast";
import { Sheet } from "./Sheet";
import s from "./community.module.css";

type Step = "menu" | "report" | "block" | "delete";
type Kind = CommunityTarget["kind"];

const NOUNS: Record<Kind, string> = { posts: "글을", comments: "댓글을", feedPosts: "글을", feedComments: "댓글을", stories: "스토리를", members: "프로필을", accounts: "계정을", shopReviews: "한 줄을", storyAnswers: "답을" };
const DELETES: Partial<Record<Kind, string>> = { posts: "글에 달린 댓글도 함께 지워요. 되돌릴 수 없어요.", feedPosts: "사진과 댓글도 함께 지워요. 되돌릴 수 없어요." };

/** 글이나 댓글의 점 세 개. 내 것이면 고치기와 지우기, 남의 것이면 신고와 차단이 나온다. onGone은 지우거나 차단해서 더 볼 수 없을 때 부른다. 올린 뒤에 고칠 수 없는 것이면 onEdit을 빼고, 남의 것인데 신고할 것이 없으면 reportable을 끈다. onToggle은 창이 열리고 닫힐 때 부른다. 지우는 방법이 다르면 onDelete를, 함께 지우는 것이 댓글이 아니면 deleteDesc를 준다. look은 창의 모양을, icon은 점 세 개를 바꾼다. */
export function ContentMenu({ target, mine, anonymous, reportable = true, removable = false, onEdit, onGone, onToggle, onDelete, deleteDesc, official = false, look, icon }: { /** 단체의 이름으로 올린 것이나 단체의 프로필인지 */ official?: boolean; target: CommunityTarget; mine: boolean; anonymous: boolean; reportable?: boolean; /** 남이 쓴 것이지만 내가 지울 수 있는지 */ removable?: boolean; onEdit?: () => void; onGone: () => void; onToggle?: (open: boolean) => void; onDelete?: () => Promise<unknown>; deleteDesc?: string; /** 창에 더할 클래스. 단추의 자리를 --top, --bottom으로 알려 준다. step은 지금 창이다 */ look?: (step: Step) => string; icon?: ReactNode }) {
  const [step, setStep] = useState<Step | null>(null), [busy, setBusy] = useState(false), [place, setPlace] = useState<CSSProperties>();
  const close = () => { setStep(null); onToggle?.(false); }, noun = NOUNS[target.kind], dress = (at: Step) => ({ className: look?.(at), style: place, onClose: close });
  async function run(action: () => Promise<unknown>, done: string, after?: () => void) {
    setBusy(true);
    const ok = await attempt(action);
    setBusy(false);
    close();
    if (ok) { toast(done); after?.(); }
  }
  return (
    <>
      <button type="button" className={s.iconButton} aria-label={`${noun.slice(0, -1)} 더 보기`} onClick={(e) => { const { top, bottom } = e.currentTarget.getBoundingClientRect(); setPlace({ "--top": `${top}px`, "--bottom": `${bottom}px` } as CSSProperties); setStep("menu"); onToggle?.(true); }}>{icon ?? <Icon name="more" size={20} />}</button>
      {step === "menu" ? (
        <Sheet key="menu" title="무엇을 할까요?" {...dress("menu")}>
          {mine ? <>{onEdit ? <button type="button" onClick={() => { close(); onEdit(); }}>고치기</button> : null}<button type="button" data-danger="" onClick={() => setStep("delete")}>지우기</button></>
            : <>{reportable ? <button type="button" data-danger="" onClick={() => setStep("report")}>신고하기</button> : null}{removable ? <button type="button" data-danger="" onClick={() => setStep("delete")}>지우기</button> : null}<button type="button" data-danger="" onClick={() => setStep("block")}>{official ? "이 계정 차단하기" : "이 학생 차단하기"}</button></>}
        </Sheet>
      ) : null}
      {step === "report" ? (
        <Sheet key="report" title="왜 신고해요?" desc="누가 신고했는지는 다른 학생에게 알리지 않아요." {...dress("report")}>
          {REASONS.map((r) => <button key={r.value} type="button" disabled={busy} onClick={() => run(() => reportContent(target, r.value), "신고했어요. 확인할게요.")}>{r.label}</button>)}
        </Sheet>
      ) : null}
      {step === "block" ? (
        <Sheet key="block" title={official ? "이 계정을 차단할까요?" : "이 학생을 차단할까요?"} {...dress("block")}
          desc={official ? "이 단체의 사진과 스토리, 댓글이 보이지 않고 팔로우도 끊어요. 내 정보에서 언제든 풀 수 있어요." : target.kind.startsWith("feed") || target.kind === "stories" || target.kind === "storyAnswers" || target.kind === "members" ? "이 학생의 사진과 스토리, 이름을 보이고 쓴 글과 댓글이 보이지 않아요. 내 정보에서 언제든 풀 수 있어요." : `이 학생이 ${anonymous ? "익명으로 쓴" : "익명이 아닌 이름으로 쓴"} 글과 댓글이 보이지 않아요. 내 정보에서 언제든 풀 수 있어요.`}
          action={<Button variant="danger" disabled={busy} onClick={() => run(() => blockAuthor(target), "차단했어요", onGone)}>차단하기</Button>} />
      ) : null}
      {step === "delete" ? (
        <Sheet key="delete" title={`이 ${noun} 지울까요?`} desc={deleteDesc ?? (official ? "단체의 프로필과 피드에서 사라져요. 되돌릴 수 없어요." : undefined) ?? DELETES[target.kind] ?? "되돌릴 수 없어요."} {...dress("delete")}
          action={<Button variant="danger" disabled={busy} onClick={() => run(onDelete ?? (() => deleteContent(target)), `${noun} 지웠어요`, onGone)}>지우기</Button>} />
      ) : null}
    </>
  );
}
