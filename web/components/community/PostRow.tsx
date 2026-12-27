import Link from "next/link";
import { Icon } from "@/components/Icon";
import { Skeleton, THREE } from "@/components/Skeleton";
import { attachmentUrl, type PostSummary } from "@/lib/api";
import { ago, postHref } from "@/lib/community";
import c from "./community.module.css";
import s from "./post.module.css";

/** boardLabel은 공간 안에서처럼 게시판을 짧게 부를 때 준다. */
export function PostRow({ post, showBoard, boardLabel = post.boardName }: { post: PostSummary; showBoard: boolean; boardLabel?: string }) {
  return (
    <li className={s.item}>
      <Link href={postHref(post)} className={s.row}>
        <span>
          <strong>{post.title}</strong>
          <p>{post.preview}</p>
          <span className={s.meta}>
            {post.likeCount ? <span data-like="" aria-label={`좋아요 ${post.likeCount}개`}><Icon name="heart" size={15} />{post.likeCount}</span> : null}
            {post.commentCount ? <span data-comment="" aria-label={`댓글 ${post.commentCount}개`}><Icon name="chat" size={15} />{post.commentCount}</span> : null}
            {post.fileCount ? <span aria-label={`붙인 파일 ${post.fileCount}개`}><Icon name="clip" size={15} />{post.fileCount}</span> : null}
            <small>{ago(post.createdAt)}</small><small data-name="">{post.author}</small>{showBoard ? <small>{boardLabel}</small> : null}
          </span>
        </span>
        {/* eslint-disable-next-line @next/next/no-img-element */}
        {post.imageId ? <img src={attachmentUrl(post.id, post.imageId)} alt="" width={74} height={74} loading="lazy" /> : null}
      </Link>
    </li>
  );
}

/** 글 목록을 기다리는 동안의 자리 */
export const PostRowsSkeleton = () => <ul className={c.rows} inert>{THREE.map((i) => <li key={i} className={s.item}><div className={s.row}><span><strong><Skeleton w="60%" /></strong><p><Skeleton /></p><span className={s.meta}><Skeleton w="45%" /></span></span></div></li>)}</ul>;
