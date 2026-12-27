"use client";

import { Icon } from "@/components/Icon";
import { setLike, setScrap } from "@/lib/api";
import { useToggle } from "@/lib/useToggle";
import s from "./post.module.css";

/** 본문 아래 줄에 필요한 글의 값. 스크랩할 수 없는 글이면 scrapped가 없다 */
export type ActionsOf = { id: string; mine: boolean; liked: boolean; likeCount: number; scrapped?: boolean; scrapCount?: number };

function Scrap({ id, scrapped, count }: { id: string; scrapped: boolean; count: number }) {
  const { on, total, toggle } = useToggle(scrapped, count, (next) => setScrap(id, next));
  return <button type="button" className="hit" aria-pressed={on} onClick={toggle}><Icon name="bookmark" size={18} />스크랩{total ? ` ${total}` : ""}</button>;
}

/** 본문 아래 줄: 좋아요, 댓글, 스크랩. 내가 쓴 글에는 좋아요를 누를 수 없고 수만 보인다. 댓글을 누르면 댓글 칸으로 간다. */
export function PostActions({ post, comments, onComment }: { post: ActionsOf; comments: number; onComment: () => void }) {
  const { on, total, toggle } = useToggle(post.liked, post.likeCount, (next) => setLike({ kind: "posts", id: post.id }, next));
  return (
    <div className={s.actions}>
      <button type="button" className={post.mine ? undefined : "hit"} aria-pressed={on} disabled={post.mine} onClick={toggle}><Icon name="heart" size={18} />좋아요{total ? ` ${total}` : ""}</button>
      <button type="button" onClick={onComment}><Icon name="chat" size={18} />댓글{comments ? ` ${comments}` : ""}</button>
      {post.scrapped === undefined ? null : <Scrap id={post.id} scrapped={post.scrapped} count={post.scrapCount ?? 0} />}
    </div>
  );
}
