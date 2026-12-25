import Link from "next/link";
import { Icon } from "@/components/Icon";
import { attachmentUrl, type PostSummary } from "@/lib/api";
import { ago, postHref } from "@/lib/community";
import s from "./community.module.css";

/** boardLabel은 공간 안에서처럼 게시판을 짧게 부를 때 준다. */
export function PostRow({ post, showBoard, boardLabel = post.boardName }: { post: PostSummary; showBoard: boolean; boardLabel?: string }) {
  return (
    <li>
      <Link href={postHref(post)} className={s.row}>
        <span className={s.lead}>
          <span><strong>{post.title}</strong><p>{post.preview}</p></span>
          {/* eslint-disable-next-line @next/next/no-img-element */}
          {post.imageId ? <img src={attachmentUrl(post.id, post.imageId)} alt="" width={84} height={84} loading="lazy" /> : null}
        </span>
        <span className={s.meta}>
          <span>{showBoard ? `${boardLabel} · ` : ""}{post.author} · {ago(post.createdAt)}</span>
          <span className={s.counts}>
            {post.fileCount ? <span aria-label={`붙인 파일 ${post.fileCount}개`}><Icon name="clip" size={16} />{post.fileCount}</span> : null}
            <span aria-label={`좋아요 ${post.likeCount}개`}><Icon name="heart" size={16} />{post.likeCount}</span>
            <span aria-label={`댓글 ${post.commentCount}개`}><Icon name="chat" size={16} />{post.commentCount}</span>
          </span>
        </span>
      </Link>
    </li>
  );
}
