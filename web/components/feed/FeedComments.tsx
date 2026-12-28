"use client";

import Link from "next/link";
import { useState, type ReactNode, type RefObject } from "react";
import { Avatar } from "@/components/Avatar";
import { Icon, playHit } from "@/components/Icon";
import { AuthorName, UploadedBy } from "@/components/official/Author";
import { OfficialLogo } from "@/components/official/OfficialLogo";
import { WriterSheet } from "@/components/official/WriterPicker";
import o from "@/components/official/official.module.css";
import { ApiError, createFeedComment, getFeedComments, getMyOfficials, putFeedComment, setLike, type FeedComment, type FeedPost, type MyOfficial } from "@/lib/api";
import { attempt } from "@/lib/community";
import { markGone, patchPost } from "@/lib/feed";
import { useKept } from "@/lib/kept";
import { useMe } from "@/lib/me";
import { authorLabel, authorPath } from "@/lib/official";
import { useLoad } from "@/lib/useLoad";
import s from "./feed.module.css";
import { Glyph } from "./Glyph";
import { Face, FeedMenu, shortAgo } from "./PostParts";

type Writing = { reply?: FeedComment; edit?: FeedComment };

/** 댓글이나 답글 하나. 좋아요는 바로 바뀌고 요청이 실패하면 되돌린다 */
function Comment({ comment: it, author, onReply, onEdit, onGone }: { comment: FeedComment; author: NonNullable<FeedComment["author"]>; onReply?: () => void; onEdit: () => void; onGone: () => void }) {
  const [liked, setLiked] = useState(it.liked), [busy, setBusy] = useState(false), likes = it.likeCount + Number(liked) - Number(it.liked);
  async function like(e: React.MouseEvent<HTMLButtonElement>) {
    playHit(e.currentTarget);
    if (busy) return;
    setBusy(true);
    setLiked(!liked);
    if (!(await attempt(() => setLike({ kind: "feedComments", id: it.id }, !liked)))) setLiked(liked);
    setBusy(false);
  }
  return (
    <div className={s.comment}>
      <Face author={author} size={32} />
      <div>
        <p><Link href={authorPath(author)}><AuthorName author={author} /></Link>{it.postAuthor ? <em>글쓴이</em> : null} {it.content}</p>
        <UploadedBy uploader={it.uploader} comment />
        <div className={s.meta}>
          <small>{shortAgo(it.createdAt)}</small>
          {likes ? <small>좋아요 {likes}개</small> : null}
          {onReply ? <button type="button" onClick={onReply}>답글 달기</button> : null}
          <FeedMenu target={{ kind: "feedComments", id: it.id }} mine={it.mine} anonymous={false} official={!!author.official} onEdit={onEdit} onGone={onGone} />
        </div>
      </div>
      <button type="button" className={s.commentLike} aria-pressed={liked} aria-label={`댓글 좋아요 ${likes}개`} onClick={like}><Glyph name="heart" size={12} /></button>
    </div>
  );
}

/** 사진의 댓글과 댓글 칸. 내 이름이나 맡은 단체의 이름으로 쓴다. 친구에게만 보인 글에는 단체 이름으로 쓸 수 없다. children은 둘 사이에 놓는다. 글쓴이를 차단해 글도 볼 수 없게 되면 onPostGone을 부른다 */
export function FeedComments({ post, first, input, children, onPostGone }: { post: FeedPost; first: FeedComment[]; input: RefObject<HTMLTextAreaElement | null>; children: ReactNode; onPostGone: () => void }) {
  const me = useMe(), postId = post.id, { value: managed } = useLoad(getMyOfficials);
  const accounts = post.audience === "ALL" ? (managed ?? []).filter((it) => it.open) : [];
  const [account, setAccount] = useState<MyOfficial | null>(null), [picking, setPicking] = useState(false);
  const [comments, setComments] = useState(first), [sending, setSending] = useState(false);
  const [writing, setWriting] = useKept<Writing>("writing", {}), [text, setText] = useKept("text", "");
  const [opened, setOpened] = useState<string[]>([]);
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
    if (await attempt(() => (edit ? putFeedComment(edit.id, text) : createFeedComment(postId, { parentId: reply?.id ?? null, content: text, accountId: account?.id ?? null })))) {
      setText("");
      setWriting({});
      if (reply) setOpened([...opened, reply.id]);
      await reload();
    }
    setSending(false);
  }
  const row = (it: FeedComment, isReply: boolean) => !it.author ? <p className={s.deleted}>지운 댓글이에요</p>
    : <Comment key={`${it.liked}${it.likeCount}`} comment={it} author={it.author} onReply={isReply ? undefined : () => write({ reply: it })} onEdit={() => write({ edit: it })} onGone={() => { if (!it.mine) markGone(it.author!.memberId); void reload(); }} />;
  function replies({ id, replies: found }: FeedComment) {
    const open = opened.includes(id);
    return (
      <>
        <button type="button" className={s.replies} aria-expanded={open} onClick={() => setOpened(open ? opened.filter((it) => it !== id) : [...opened, id])}>{open ? "답글 숨기기" : `답글 ${found.length}개 보기`}</button>
        {open ? <ul>{found.map((r) => <li key={r.id}>{row(r, true)}</li>)}</ul> : null}
      </>
    );
  }
  const doing = writing.edit ? "댓글을 고치고 있어요" : writing.reply?.author ? `${authorLabel(writing.reply.author)}에게 답글을 쓰고 있어요` : null;
  return (
    <>
      <section className={s.comments} aria-label="댓글">
        {post.content ? <div className={`${s.comment} ${s.lead}`}><Face author={post.author} size={32} /><div><p><Link href={authorPath(post.author)}><AuthorName author={post.author} /></Link> {post.content}</p><div className={s.meta}><small>{shortAgo(post.createdAt)}</small></div></div></div> : null}
        {comments.length ? <ul>{comments.map((it) => <li key={it.id}>{row(it, false)}{it.replies.length ? replies(it) : null}</li>)}</ul>
          : <p className={s.first}><b>첫 댓글을 남겨 보세요</b>사진을 보고 떠오른 말을 적어 주세요.</p>}
      </section>
      {children}
      <form className={s.say} onSubmit={send}>
        {doing ? <p>{doing}<button type="button" onClick={() => write({})}>그만두기</button></p> : null}
        {account && !writing.edit ? <p>{account.name} 이름으로 남겨요</p> : null}
        <div>
          {accounts.length && !writing.edit ? <button type="button" className={o.commenter} aria-label={`${account?.name ?? me.name} 이름으로 남겨요. 누르면 바꿔요`} aria-haspopup="dialog" onClick={() => setPicking(true)}><span className={s.face}>{account ? <OfficialLogo name={account.name} url={account.logoUrl} size={32} /> : <Avatar code={me.avatar} photo={me.photoUrl} size={22} />}</span><i><Icon name="down" size={12} /></i></button>
            : <span className={`${s.face} ${s.phoneOnly}`}><Avatar code={me.avatar} photo={me.photoUrl} size={22} /></span>}
          <textarea ref={input} rows={1} maxLength={1000} aria-label={writing.reply ? "답글" : "댓글"} placeholder={writing.reply ? "답글 달기..." : "댓글 달기..."} value={text} onChange={(e) => setText(e.target.value)} />
          <button type="submit" disabled={!text.trim() || sending}>게시</button>
        </div>
      </form>
      {picking ? <WriterSheet accounts={accounts} value={account} onChange={setAccount} title="누구 이름으로 남길까요?" onClose={() => setPicking(false)} /> : null}
    </>
  );
}
