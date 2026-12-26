"use client";

import { useEffect, useRef, useState } from "react";
import { BackLink, useGoBack } from "@/components/BackLink";
import c from "@/components/community/community.module.css";
import { Icon } from "@/components/Icon";
import { Skeleton, Waiting } from "@/components/Skeleton";
import { LoadFailed, Missing, SectionFailed } from "@/components/state/AppStates";
import { FEED } from "@/app/(app)/community/service";
import { ApiError, getFeedComments, getFeedPost, type FeedComment, type FeedPost } from "@/lib/api";
import { reasonOf } from "@/lib/community";
import { settlePosts, useChanges, useKeys } from "@/lib/feed";
import s from "./feed.module.css";
import { FeedComments } from "./FeedComments";
import { Overlay } from "./Overlay";
import { Photos, PostActions, PostHead, PostUploader } from "./PostParts";

function Detail({ post: found, comments, onGone }: { post: FeedPost; comments: FeedComment[]; onGone: () => void }) {
  const root = useRef<HTMLElement>(null), input = useRef<HTMLTextAreaElement>(null), [at, setAt] = useState(0);
  const post = useChanges().patched(found);
  useKeys(root, (e) => {
    const next = at + (e.key === "ArrowRight" ? 1 : e.key === "ArrowLeft" ? -1 : 0);
    if (next !== at && next >= 0 && next < post.photos.length) { e.preventDefault(); setAt(next); }
  });
  return (
    <article ref={root} className={s.detail}>
      <Photos post={post} at={at} onAt={setAt} lazy={false} />
      <div className={s.side}>
        <PostHead post={post} onGone={onGone} />
        {post.content ? <p className={s.text}>{post.content}</p> : null}
        <PostUploader post={post} />
        <FeedComments post={post} first={comments} input={input} onPostGone={onGone} actions={<PostActions post={post} at={at} onComment={() => input.current?.focus()} />} />
      </div>
    </article>
  );
}

const WaitingPost = () => (
  <Waiting>
    <div className={s.detail}>
      <div className={s.photos} style={{ "--ratio": 0.8 } as React.CSSProperties} />
      <div className={s.side}><div className={s.by}><Skeleton w="36px" h="36px" /><span><b><Skeleton w="5em" /></b><small><Skeleton w="9em" /></small></span></div><p className={s.text}><Skeleton /><Skeleton w="60%" /></p></div>
    </div>
  </Waiting>
);

/** 피드 글 하나와 댓글. over면 보던 화면 위에 창으로 열고, 아니면 한 화면으로 보인다 */
export function PostDetail({ id, over = false }: { id: string; over?: boolean }) {
  const goBack = useGoBack(FEED);
  const [found, setFound] = useState<{ post: FeedPost; comments: FeedComment[] } | null>(null), [error, setError] = useState<unknown>(null);
  useEffect(() => {
    let alive = true;
    Promise.all([getFeedPost(id), getFeedComments(id)]).then(([post, comments]) => { if (alive) { settlePosts([post]); setFound({ post, comments }); } }, (err) => { if (alive) setError(err); });
    return () => { alive = false; };
  }, [id]);
  // 주소가 글 번호 모양이 아니면 400, 지웠거나 볼 수 없는 글이면 404다
  const missing = error instanceof ApiError && (error.status === 404 || error.status === 400);
  const content = found ? <Detail {...found} onGone={goBack} /> : <WaitingPost />;
  if (!over) {
    if (error) return missing ? <Missing title="글을 찾지 못했어요" /> : <LoadFailed title="글을 불러오지 못했어요" desc={reasonOf(error)} />;
    return <div className={s.alone}><BackLink className={`${c.back} hit`} home={FEED} />{content}</div>;
  }
  return (
    <Overlay label="사진과 댓글" className={s.postOver} onClose={goBack}>
      <button type="button" className={s.close} aria-label="닫기" onClick={goBack}><Icon name="no" size={28} /></button>
      <div className={s.box}>
        <BackLink className={`${c.back} ${s.phoneBack} hit`} />
        {error ? <SectionFailed className={s.failed} message={missing ? "글을 찾지 못했어요. 지웠거나 볼 수 없는 글이에요." : `글을 불러오지 못했어요. ${reasonOf(error)}`} /> : content}
      </div>
    </Overlay>
  );
}
