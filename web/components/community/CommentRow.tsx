"use client";

import { Icon } from "@/components/Icon";
import { setLike, type Comment } from "@/lib/api";
import { ago, isAnonymous } from "@/lib/community";
import { useToggle } from "@/lib/useToggle";
import { AuthorName } from "./AuthorName";
import { ContentMenu } from "./ContentMenu";
import { WriterFace } from "./WriterFace";
import s from "./post.module.css";

/** 댓글이나 답글 하나. 답글에는 다시 답글을 달 수 없어 onReply가 없다. */
export function CommentRow({ comment: c, onReply, onEdit, onGone }: { comment: Comment; onReply?: () => void; onEdit: () => void; onGone: () => void }) {
  const { on, total, toggle } = useToggle(c.liked, c.likeCount, (next) => setLike({ kind: "comments", id: c.id }, next));
  return (
    <>
      <div className={s.by}>
        <WriterFace size={24} />
        <span><b><AuthorName name={c.author} profileId={c.authorProfileId} /></b>{c.postAuthor ? <em>글쓴이</em> : null}</span>
        <div className={s.acts}>
          {onReply ? <button type="button" aria-label="답글 쓰기" onClick={onReply}><Icon name="chat" size={16} /></button> : null}
          <button type="button" className={c.mine ? undefined : "hit"} aria-label={`좋아요${total ? ` ${total}` : ""}`} aria-pressed={on} disabled={c.mine} onClick={toggle}><Icon name="heart" size={16} /></button>
          <ContentMenu target={{ kind: "comments", id: c.id }} mine={c.mine} anonymous={isAnonymous(c.author)} onEdit={onEdit} onGone={onGone} icon={<Icon name="more" size={16} />} />
        </div>
      </div>
      <p>{c.content}</p>
      <small>{ago(c.createdAt)}{total ? <span data-on={on ? "" : undefined} aria-hidden="true"><Icon name="heart" size={14} />{total}</span> : null}</small>
    </>
  );
}
