"use client";

import Link from "next/link";
import { useState, type ReactNode, type RefObject } from "react";
import { Avatar } from "@/components/Avatar";
import { Button } from "@/components/Button";
import c from "@/components/community/community.module.css";
import { ContentMenu } from "@/components/community/ContentMenu";
import { LikeButton } from "@/components/community/LikeButton";
import { ApiError, createFeedComment, getFeedComments, putFeedComment, type FeedComment } from "@/lib/api";
import { ago, attempt } from "@/lib/community";
import { markGone, patchPost } from "@/lib/feed";
import { useKept } from "@/lib/kept";
import s from "./feed.module.css";

type Writing = { reply?: FeedComment; edit?: FeedComment };

/** 사진의 댓글과 댓글 칸. 이름으로만 쓴다. actions는 둘 사이에 놓는다. 글쓴이를 차단해 글도 볼 수 없게 되면 onPostGone을 부른다 */
export function FeedComments({ postId, first, input, actions, onPostGone }: { postId: string; first: FeedComment[]; input: RefObject<HTMLTextAreaElement | null>; actions: ReactNode; onPostGone: () => void }) {
  const [comments, setComments] = useState(first), [sending, setSending] = useState(false);
  const [writing, setWriting] = useKept<Writing>("writing", {}), [text, setText] = useKept("text", "");
  const reload = () => attempt(async () => {
    try {
      const found = await getFeedComments(postId);
      setComments(found);
      patchPost(postId, { commentCount: found.reduce((n, it) => n + Number(!it.deleted) + it.replies.filter((r) => !r.deleted).length, 0) });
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
    if (await attempt(() => (edit ? putFeedComment(edit.id, text) : createFeedComment(postId, { parentId: reply?.id ?? null, content: text })))) {
      setText("");
      setWriting({});
      await reload();
    }
    setSending(false);
  }
  const row = (it: FeedComment, isReply: boolean) => !it.author ? <p className={s.deleted}>지운 댓글이에요</p> : (
    <div className={s.comment}>
      <Avatar code={it.author.avatar} size={32} />
      <div>
        <p className={s.name}><Link href={`/members/${it.author.memberId}`}>{it.author.name}</Link>{it.postAuthor ? <em>글쓴이</em> : null}<small>{ago(it.createdAt)}</small></p>
        <p>{it.content}</p>
        <div className={c.commentActs}>
          <LikeButton key={`${it.liked}${it.likeCount}`} target={{ kind: "feedComments", id: it.id }} mine={false} liked={it.liked} count={it.likeCount} className={c.smallLike} size={17} />
          {isReply ? null : <button type="button" onClick={() => write({ reply: it })}>답글 쓰기</button>}
        </div>
      </div>
      <ContentMenu target={{ kind: "feedComments", id: it.id }} mine={it.mine} anonymous={false} onEdit={() => write({ edit: it })} onGone={() => { if (!it.mine) markGone(it.author!.memberId); void reload(); }} />
    </div>
  );
  const doing = writing.edit ? "댓글을 고치고 있어요" : writing.reply ? `${writing.reply.author?.name} 님에게 답글을 쓰고 있어요` : null;
  return (
    <>
      <section className={s.comments} aria-label="댓글">
        {comments.length ? <ul>{comments.map((it) => <li key={it.id}>{row(it, false)}{it.replies.length ? <ul>{it.replies.map((r) => <li key={r.id}>{row(r, true)}</li>)}</ul> : null}</li>)}</ul>
          : <p className={s.first}><b>첫 댓글을 남겨 보세요</b>사진을 보고 떠오른 말을 적어 주세요.</p>}
      </section>
      {actions}
      <form className={`${c.say} ${s.say}`} onSubmit={send}>
        {doing ? <p>{doing}<button type="button" onClick={() => write({})}>그만두기</button></p> : null}
        <div>
          <textarea ref={input} rows={1} maxLength={1000} aria-label={writing.reply ? "답글" : "댓글"} placeholder={writing.reply ? "답글을 적어 보세요" : "댓글을 적어 보세요"} value={text} onChange={(e) => setText(e.target.value)} />
          <Button type="submit" variant="danger" disabled={!text.trim() || sending}>올리기</Button>
        </div>
      </form>
    </>
  );
}
