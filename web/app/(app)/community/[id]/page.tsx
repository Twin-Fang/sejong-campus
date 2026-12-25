"use client";

import { useRouter } from "next/navigation";
import { use, useEffect, useState } from "react";
import { BackLink } from "@/components/BackLink";
import { Attachments } from "@/components/community/Attachments";
import { AuthorName } from "@/components/community/AuthorName";
import { Comments } from "@/components/community/Comments";
import { ContentMenu } from "@/components/community/ContentMenu";
import { LikeButton } from "@/components/community/LikeButton";
import s from "@/components/community/community.module.css";
import { NextPosts } from "@/components/community/NextPosts";
import { Skeleton } from "@/components/Skeleton";
import { LoadFailed, Missing } from "@/components/state/AppStates";
import { ApiError, attachmentUrl, getComments, getPost, type Comment, type Post } from "@/lib/api";
import { ago, BOARD_HOMES, reasonOf } from "@/lib/community";

export default function PostPage({ params }: { params: Promise<{ id: string }> }) {
  const { id } = use(params), router = useRouter();
  const [found, setFound] = useState<{ post: Post; comments: Comment[] } | null>(null), [error, setError] = useState<unknown>(null);
  useEffect(() => {
    let alive = true;
    Promise.all([getPost(id), getComments(id)]).then(([post, comments]) => {
      if (!alive) return;
      // 알림에서 온 판매 글과 연구실 글은 따로 만든 화면에서 본다
      const home = BOARD_HOMES[post.boardId];
      if (home) router.replace(`${home}/${id}`);
      else setFound({ post, comments });
    }, (err) => { if (alive) setError(err); });
    return () => { alive = false; };
  }, [id, router]);
  // 주소가 글 번호 모양이 아니면 400, 지웠거나 볼 수 없는 글이면 404다
  if (error instanceof ApiError && (error.status === 404 || error.status === 400)) return <Missing title="글을 찾지 못했어요" />;
  if (error) return <LoadFailed title="글을 불러오지 못했어요" desc={reasonOf(error)} />;
  if (!found) return <div className={s.post}><BackLink className={`${s.back} hit`} /><div inert><p className={s.board}><Skeleton w="3em" /></p><h1><Skeleton w="70%" /></h1><p className={s.author}><Skeleton w="12em" /></p><p className={s.content}><Skeleton /><Skeleton w="60%" /></p></div></div>;
  const { post, comments } = found, leave = () => router.replace("/community/boards");
  return (
    <div className={s.post}>
      <div className={s.postTop}>
        <BackLink className={`${s.back} hit`} />
        <ContentMenu target={{ kind: "posts", id }} mine={post.mine} anonymous={post.authorDisplay === "ANONYMOUS"} onEdit={() => router.push(`/community/${id}/edit`)} onGone={leave} />
      </div>
      <article>
        <p className={s.board}>{post.boardName}</p>
        <h1>{post.title}</h1>
        <p className={s.author}><AuthorName name={post.author} profileId={post.authorProfileId} /> · {ago(post.createdAt)}</p>
        <p className={s.content}>{post.content}</p>
        <Attachments files={post.files} urlOf={(fileId) => attachmentUrl(id, fileId)} />
        <LikeButton target={{ kind: "posts", id }} mine={post.mine} liked={post.liked} count={post.likeCount} className={s.like} size={22} />
      </article>
      {/* 익명으로 쓴 내 글에 댓글을 달다가 이름이 드러나지 않게 글과 같은 익명으로 시작한다 */}
      <Comments postId={id} first={comments} as={post.mine && post.authorDisplay === "ANONYMOUS" ? "ANONYMOUS" : undefined} onPostGone={leave}><NextPosts id={id} boardId={post.boardId} /></Comments>
    </div>
  );
}
