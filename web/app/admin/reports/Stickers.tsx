import { useState } from "react";
import { Button } from "@/components/Button";
import { Dialog } from "@/components/Dialog";
import { deleteReportedFeed, handleReport, type AdminSticker } from "@/lib/api";
import { AdminLink as Link } from "../AdminLink";
import c from "../community/community.module.css";
import { Deleted } from "../members/Deleted";
import { formatTime } from "../settings/formatTime";

const LABELS: Record<AdminSticker["type"], string> = { MENTION: "언급", LINK: "링크", POLL: "설문", QUESTION: "질문", REACTION: "공감 이모지", SLIDER: "이모지 막대" };
type Props = { stickers: AdminSticker[]; busy: boolean; run: (work: () => Promise<unknown>, done: string) => Promise<void> };

/** 신고된 스토리에 얹은 것과 질문에 온 답. 답은 신고가 없어도 여기서 숨기거나 지운다 */
export function Stickers({ stickers, busy, run }: Props) {
  const [deleting, setDeleting] = useState<string | null>(null);
  const target = (id: string) => ({ target: "STORY_ANSWER" as const, id });
  return (
    <>
      <dl className={c.info}>
        {stickers.map((it) => (
          <div key={it.id}>
            <dt>{LABELS[it.type]}</dt>
            <dd>
              {it.mention ? <Link href={`/admin/members/${it.mention.memberId}`}>{it.mention.studentId} {it.mention.name}</Link> : [it.emoji, it.text].filter(Boolean).join(" ") || "물음 없이 올렸어요"}
              {/* 어떤 곳인지 모르는 주소라 누를 수 없게 글로만 보인다 */}
              {it.url ? <small>{it.url}</small> : null}
              {it.options.length ? <small>보기: {it.options.join(", ")}</small> : null}
              {it.type === "QUESTION" ? <small>{it.answers.length ? `답 ${it.answers.length}개` : "아직 온 답이 없어요"}</small> : null}
              {it.answers.length ? <ul className={c.answers}>{it.answers.map((answer) => (
                <li key={answer.id}>
                  {answer.content}
                  <small><Link href={`/admin/members/${answer.member.memberId}`}>{answer.member.studentId} {answer.member.name}</Link> · {formatTime(answer.createdAt)}{answer.deletedAt ? <> · <Deleted at={answer.deletedAt} /></> : answer.hidden ? " · 숨겼어요" : ""}</small>
                  {answer.deletedAt ? null : <span className={c.acts}>
                    <Button disabled={busy} onClick={() => void run(() => handleReport(target(answer.id), answer.hidden ? "RESTORE" : "HIDE"), answer.hidden ? "다시 보여요" : "숨겼어요")}>{answer.hidden ? "다시 보이기" : "숨기기"}</Button>
                    <Button disabled={busy} onClick={() => setDeleting(answer.id)}>지우기</Button>
                  </span>}
                </li>
              ))}</ul> : null}
            </dd>
          </div>
        ))}
      </dl>
      <Dialog open={!!deleting} onClose={() => setDeleting(null)} title="답을 완전히 지울까요?"
        actions={<><Button onClick={() => setDeleting(null)}>닫기</Button><Button variant="danger" onClick={() => { const id = deleting!; setDeleting(null); void run(() => deleteReportedFeed(target(id)), "지웠어요"); }}>지우기</Button></>}>
        되돌릴 수 없어요. 잠시 가리려면 숨기기를 쓰세요.
      </Dialog>
    </>
  );
}
