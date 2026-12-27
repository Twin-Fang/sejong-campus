"use client";

import { useRef, useState, type ReactNode } from "react";
import { Button } from "@/components/Button";
import { Icon } from "@/components/Icon";
import { ApiError, createComment, getComments, putComment, type AuthorDisplay, type Comment } from "@/lib/api";
import { ago, attempt, DISPLAYS, isAnonymous, myLabel } from "@/lib/community";
import { useKept } from "@/lib/kept";
import { useMe } from "@/lib/me";
import { AuthorName } from "./AuthorName";
import { ContentMenu } from "./ContentMenu";
import { LikeButton } from "./LikeButton";
import { Sheet } from "./Sheet";
import s from "./community.module.css";

type Writing = { reply?: Comment; edit?: Comment };

/** 댓글 목록과 댓글 칸. 쓰거나 지우면 목록을 다시 받는다. as는 처음에 골라 둘 이름 표시다. onPostGone은 글쓴이의 댓글에서 차단해 글도 볼 수 없게 됐을 때 부른다. children은 목록과 댓글 칸 사이에 놓는다. */
export function Comments({ postId, first, as = "PARTIAL", onPostGone, children }: { postId: string; first: Comment[]; as?: AuthorDisplay; onPostGone: () => void; children?: ReactNode }) {
  const me = useMe();
  const [comments, setComments] = useState(first);
  const [writing, setWriting] = useKept<Writing>("writing", {}), [text, setText] = useKept("text", "");
  const [display, setDisplay] = useKept<AuthorDisplay>("display", as), [picking, setPicking] = useState(false), [sending, setSending] = useState(false);
  const input = useRef<HTMLTextAreaElement>(null);
  const count = comments.reduce((n, c) => n + Number(!c.deleted) + c.replies.length, 0);
  const reload = () => attempt(async () => setComments(await getComments(postId)));
  const reloadAfterGone = () => attempt(async () => {
    try {
      setComments(await getComments(postId));
    } catch (err) {
      if (err instanceof ApiError && err.status === 404) onPostGone();
      else throw err;
    }
  });
  function write(next: Writing) {
    setWriting(next);
    setText(next.edit?.content ?? "");
    input.current?.focus();
  }
  async function send(e: React.FormEvent) {
    e.preventDefault();
    if (!text.trim() || sending) return;
    setSending(true);
    const { edit, reply } = writing;
    const ok = await attempt(() => (edit ? putComment(edit.id, text) : createComment(postId, { parentId: reply?.id ?? null, content: text, authorDisplay: display })));
    if (ok) { setText(""); setWriting({}); await reload(); }
    setSending(false);
  }
  const row = (c: Comment, isReply: boolean) => c.deleted ? <p className={s.gone}>지운 댓글이에요</p> : (
    <div className={s.comment} data-reply={isReply ? "" : undefined}>
      {isReply ? <Icon name="reply" size={18} /> : null}
      <div className={s.by}>
        <b><AuthorName name={c.author} profileId={c.authorProfileId} /></b>{c.postAuthor ? <em>글쓴이</em> : null}<small>{ago(c.createdAt)}</small>
        <ContentMenu target={{ kind: "comments", id: c.id }} mine={c.mine} anonymous={isAnonymous(c.author)} onEdit={() => write({ edit: c })} onGone={reloadAfterGone} />
      </div>
      <p>{c.content}</p>
      <div className={s.commentActs}>
        <LikeButton key={`${c.liked}${c.likeCount}`} target={{ kind: "comments", id: c.id }} mine={c.mine} liked={c.liked} count={c.likeCount} className={s.smallLike} size={17} />
        {isReply ? null : <button type="button" onClick={() => write({ reply: c })}>답글 쓰기</button>}
      </div>
    </div>
  );
  const doing = writing.edit ? "댓글을 고치고 있어요" : writing.reply ? `${writing.reply.author} 님에게 답글을 쓰고 있어요` : null;
  return (
    <>
      <section className={s.comments}>
        <h2>댓글 {count}</h2>
        {comments.length ? <ul>{comments.map((c) => <li key={c.id}>{row(c, false)}{c.replies.length ? <ul>{c.replies.map((r) => <li key={r.id}>{row(r, true)}</li>)}</ul> : null}</li>)}</ul>
          : <p className={s.none}>첫 댓글을 남겨 보세요.</p>}
      </section>
      {children}
      <form className={s.say} onSubmit={send}>
        {doing ? <p>{doing}<button type="button" onClick={() => write({})}>그만두기</button></p> : null}
        {writing.edit ? null : <button type="button" className={s.as} onClick={() => setPicking(true)} aria-label={`댓글에 보일 이름: ${myLabel(me, display)}. 누르면 바꿔요`}>{myLabel(me, display)}<Icon name="down" size={18} /></button>}
        <div>
          <textarea ref={input} rows={1} maxLength={1000} aria-label={writing.reply ? "답글" : "댓글"} placeholder={writing.reply ? "답글을 적어 보세요" : "댓글을 적어 보세요"} value={text} onChange={(e) => setText(e.target.value)} />
          <Button type="submit" variant="danger" disabled={!text.trim() || sending}>올리기</Button>
        </div>
      </form>
      {picking ? (
        <Sheet title="댓글에 이름을 어떻게 보여 줄까요?" onClose={() => setPicking(false)}>
          {DISPLAYS.map((d) => (
            <button key={d.value} type="button" aria-pressed={d.value === display} onClick={() => { setDisplay(d.value); setPicking(false); }}>
              <span>{d.label}<small>{myLabel(me, d.value)}</small></span>{d.value === display ? <Icon name="check" /> : null}
            </button>
          ))}
        </Sheet>
      ) : null}
    </>
  );
}
