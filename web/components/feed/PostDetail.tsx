"use client";

import { usePathname, useSearchParams } from "next/navigation";
import { useEffect, useRef, useState, type CSSProperties } from "react";
import { BackLink, useGoBack } from "@/components/BackLink";
import c from "@/components/community/community.module.css";
import { Skeleton, Waiting } from "@/components/Skeleton";
import { LoadFailed, Missing, SectionFailed } from "@/components/state/AppStates";
import { FEED } from "@/app/(app)/community/service";
import { ApiError, getFeedComments, getFeedPost, type FeedComment, type FeedPost } from "@/lib/api";
import { ago, reasonOf } from "@/lib/community";
import { ratioOf, settlePosts, useChanges, useKeys, useOwn } from "@/lib/feed";
import s from "./feed.module.css";
import { FeedComments } from "./FeedComments";
import { Glyph } from "./Glyph";
import { Overlay } from "./Overlay";
import { Caption, commentsPath, Photos, PostActions, PostHead, PostUploader } from "./PostParts";

const isPhone = () => matchMedia("(max-width: 760px)").matches;
const ratioStyle = (ratio: number) => ({ "--ratio": ratio }) as CSSProperties;

/** 넓은 화면은 사진 옆에 댓글을 두고, 휴대폰은 글과 댓글(talk)을 나눠 보인다 */
function Detail({ post: found, comments, talk, onGone }: { post: FeedPost; comments: FeedComment[]; talk: boolean; onGone: () => void }) {
  const root = useRef<HTMLElement>(null), input = useRef<HTMLTextAreaElement>(null), [at, setAt] = useState(0);
  const post = useChanges().patched(found), when = <small className={s.date}>{ago(post.createdAt)}</small>;
  useKeys(root, (e) => {
    const next = at + (e.key === "ArrowRight" ? 1 : e.key === "ArrowLeft" ? -1 : 0);
    if (next !== at && next >= 0 && next < post.photos.length) { e.preventDefault(); setAt(next); }
  });
  // 댓글 화면은 주소만 바꿔서, 뒤로 가면 보던 글로 돌아온다
  const openComments = () => history.pushState(null, "", commentsPath(post.id));
  return (
    <article ref={root} className={s.detail} data-talk={talk ? "" : undefined} style={ratioStyle(ratioOf(post.ratio))}>
      <Photos post={post} at={at} onAt={setAt} lazy={false} />
      <div className={s.side}>
        <PostHead post={post} onGone={onGone} />
        <FeedComments post={post} first={comments} input={input} onPostGone={onGone}>
          <div className={s.under}>
            <PostActions post={post} onComment={() => (isPhone() ? openComments() : input.current?.focus())} />
            <p className={s.likes}>{post.likeCount ? <b>좋아요 {post.likeCount.toLocaleString("ko-KR")}개</b> : "가장 먼저 좋아요를 눌러 보세요"}</p>
            <div className={s.phoneOnly}><Caption post={post} /></div>
            {post.commentCount ? <button type="button" className={`${s.all} ${s.phoneOnly}`} onClick={openComments}>댓글 {post.commentCount}개 모두 보기</button> : null}
            {when}
            <PostUploader post={post} />
          </div>
        </FeedComments>
      </div>
    </article>
  );
}

const WaitingPost = () => (
  <Waiting>
    <div className={s.detail} style={ratioStyle(0.8)}>
      <div className={s.album}><div className={s.photos} /></div>
      <div className={s.side}><div className={s.by}><span className={s.byLink}><Skeleton w="32px" h="32px" radius="full" /><Skeleton w="7em" /></span></div></div>
    </div>
  </Waiting>
);

/** 피드 글 하나와 댓글. over면 보던 화면 위에 창으로 열고, 아니면 한 화면으로 보인다 */
export function PostDetail({ id, over = false }: { id: string; over?: boolean }) {
  const goBack = useGoBack(FEED), talk = useOwn(usePathname() === `/community/feed/${id}`, useSearchParams().has("comments"));
  const [found, setFound] = useState<{ post: FeedPost; comments: FeedComment[] } | null>(null), [error, setError] = useState<unknown>(null);
  useEffect(() => {
    let alive = true;
    Promise.all([getFeedPost(id), getFeedComments(id)]).then(([post, comments]) => { if (alive) { settlePosts([post]); setFound({ post, comments }); } }, (err) => { if (alive) setError(err); });
    return () => { alive = false; };
  }, [id]);
  // 주소가 글 번호 모양이 아니면 400, 지웠거나 볼 수 없는 글이면 404다
  const missing = error instanceof ApiError && (error.status === 404 || error.status === 400);
  const content = found ? <Detail {...found} talk={talk} onGone={goBack} /> : <WaitingPost />;
  const bar = <header className={s.bar} data-own-bar={over ? undefined : ""}><button type="button" aria-label="뒤로" onClick={goBack}><Glyph name="back" /></button><b>{talk ? "댓글" : "게시물"}</b></header>;
  if (!over) {
    if (error) return missing ? <Missing title="글을 찾지 못했어요" /> : <LoadFailed title="글을 불러오지 못했어요" desc={reasonOf(error)} />;
    return <div className={`${s.alone} ${s.tone}`}><BackLink className={`${c.back} hit`} home={FEED} />{bar}{content}</div>;
  }
  return (
    <Overlay label="사진과 댓글" className={s.postOver} onClose={goBack}>
      <button type="button" className={s.close} aria-label="닫기" onClick={goBack}><Glyph name="close" size={18} /></button>
      <div className={s.box}>
        {bar}
        {error ? <SectionFailed className={s.failed} message={missing ? "글을 찾지 못했어요. 지웠거나 볼 수 없는 글이에요." : `글을 불러오지 못했어요. ${reasonOf(error)}`} /> : content}
      </div>
    </Overlay>
  );
}
