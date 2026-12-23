import Link from "next/link";
import { Icon } from "@/components/Icon";
import type { PostSummary } from "@/lib/api";
import { ago } from "@/lib/community";
import s from "./community.module.css";

export function PostRow({ post, showBoard }: { post: PostSummary; showBoard: boolean }) {
  return (
    <li>
      <Link href={post.boardName === "책 장터" ? `/market/${post.id}` : `/community/${post.id}`} className={s.row}>
        <strong>{post.title}</strong>
        <p>{post.preview}</p>
        <span className={s.meta}>
          <span>{showBoard ? `${post.boardName} · ` : ""}{post.author} · {ago(post.createdAt)}</span>
          <span className={s.counts}>
            <span aria-label={`좋아요 ${post.likeCount}개`}><Icon name="heart" size={16} />{post.likeCount}</span>
            <span aria-label={`댓글 ${post.commentCount}개`}><Icon name="chat" size={16} />{post.commentCount}</span>
          </span>
        </span>
      </Link>
    </li>
  );
}
