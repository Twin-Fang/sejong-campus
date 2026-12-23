import Link from "next/link";
import { Icon } from "@/components/Icon";
import { attachmentUrl, type PostSummary } from "@/lib/api";
import { ago } from "@/lib/community";
import s from "./community.module.css";

export function PostRow({ post, showBoard }: { post: PostSummary; showBoard: boolean }) {
  return (
    <li>
      <Link href={post.boardName === "책 장터" ? `/market/${post.id}` : `/community/${post.id}`} className={s.row}>
        <span className={s.lead}>
          <span><strong>{post.title}</strong><p>{post.preview}</p></span>
          {/* eslint-disable-next-line @next/next/no-img-element */}
          {post.imageId ? <img src={attachmentUrl(post.id, post.imageId)} alt="" width={84} height={84} loading="lazy" /> : null}
        </span>
        <span className={s.meta}>
          <span>{showBoard ? `${post.boardName} · ` : ""}{post.author} · {ago(post.createdAt)}</span>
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
