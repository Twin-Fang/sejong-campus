"use client";

import Link from "next/link";
import { useRouter } from "next/navigation";
import { use, useEffect, useState } from "react";
import { BackLink } from "@/components/BackLink";
import { Attachments } from "@/components/community/Attachments";
import { Comments } from "@/components/community/Comments";
import { ContentMenu } from "@/components/community/ContentMenu";
import { LikeButton } from "@/components/community/LikeButton";
import c from "@/components/community/community.module.css";
import { NextPosts } from "@/components/community/NextPosts";
import { PostSkeleton } from "@/components/community/PostSkeleton";
import s from "@/components/labpost/labpost.module.css";
import m from "@/components/market/market.module.css";
import { LoadFailed, Missing } from "@/components/state/AppStates";
import { ApiError, attachmentUrl, getComments, getLabPost, type Comment, type LabPostDetail } from "@/lib/api";
import { ago, reasonOf } from "@/lib/community";
import { LAB_BOARD_ID, recruitPeriod, RECRUITS, stateLabel, targetLabel } from "@/lib/labpost";

export default function RecruitPage({ params }: { params: Promise<{ id: string }> }) {
  const { id } = use(params), router = useRouter();
  const [found, setFound] = useState<{ detail: LabPostDetail; comments: Comment[] } | null>(null), [error, setError] = useState<unknown>(null);
  useEffect(() => {
    let alive = true;
    Promise.all([getLabPost(id), getComments(id)]).then(([detail, comments]) => { if (alive) setFound({ detail, comments }); }, (err) => { if (alive) setError(err); });
    return () => { alive = false; };
  }, [id]);
  if (error instanceof ApiError && (error.status === 404 || error.status === 400)) return <Missing title="글을 찾지 못했어요" />;
  if (error) return <LoadFailed title="글을 불러오지 못했어요" desc={reasonOf(error)} />;
  if (!found) return <PostSkeleton facts={6} />;
  const { detail: { post, content, applyMethod, mine, liked, likeCount, files }, comments } = found, lab = `${post.professorName} 교수 연구실`;
  const leave = () => router.replace(RECRUITS);
  return (
    <div className={c.post}>
      <div className={c.postTop}>
        <BackLink className={`${c.back} hit`} />
        <ContentMenu target={{ kind: "posts", id }} mine={mine} anonymous={false} onEdit={() => router.push(`${RECRUITS}/${id}/edit`)} onGone={leave} />
      </div>
      <article className={s.detail}>
        <p className={c.board}>{stateLabel(post)}</p>
        <h1>{post.title}</h1>
        <p className={c.author}>{post.author} · {ago(post.createdAt)}</p>
        <dl className={m.facts}>
          <div><dt>연구실</dt><dd>{post.professorKey ? <Link href={`/graduate/labs/${post.professorKey}`}>{lab}</Link> : lab}</dd></div>
          <div><dt>학과</dt><dd>{post.departments.join(", ")}</dd></div>
          {post.researchField ? <div><dt>연구분야</dt><dd>{post.researchField}</dd></div> : null}
          {post.type === "RECRUIT" ? (
            <>
              <div><dt>모집 대상</dt><dd>{targetLabel(post.targets)}</dd></div>
              <div><dt>모집 기간</dt><dd>{recruitPeriod(post)}</dd></div>
              <div><dt>지원 방법</dt><dd>{applyMethod}</dd></div>
            </>
          ) : null}
        </dl>
        <p className={c.content}>{content}</p>
        <Attachments files={files} urlOf={(fileId) => attachmentUrl(id, fileId)} />
        <LikeButton target={{ kind: "posts", id }} mine={mine} liked={liked} count={likeCount} className={c.like} size={22} />
      </article>
      <Comments postId={id} first={comments} onPostGone={leave}><NextPosts id={id} boardId={LAB_BOARD_ID} /></Comments>
    </div>
  );
}
