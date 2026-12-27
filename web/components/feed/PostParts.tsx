"use client";

import Link from "next/link";
import { useEffect, useRef, useState } from "react";
import { Button } from "@/components/Button";
import { ContentMenu } from "@/components/community/ContentMenu";
import { Sheet } from "@/components/community/Sheet";
import { Icon, playHit } from "@/components/Icon";
import { LeaveGuard } from "@/components/LeaveGuard";
import { AuthorFace, AuthorName, UploadedBy } from "@/components/official/Author";
import { putFeedPost, setFeedSave, setLike, type FeedPost } from "@/lib/api";
import { ago, attempt } from "@/lib/community";
import { markGone, patchPost, ratioOf } from "@/lib/feed";
import { authorLabel, authorPath } from "@/lib/official";
import { toast } from "@/lib/toast";
import { AudiencePicker } from "./AudiencePicker";
import s from "./feed.module.css";
import { Photo } from "./Photo";

export const OnlyFriends = () => <em className={s.only}><Icon name="people" size={16} />친구에게만</em>;

function EditSheet({ post, onClose }: { post: FeedPost; onClose: () => void }) {
  const [content, setContent] = useState(post.content), [audience, setAudience] = useState(post.audience), [busy, setBusy] = useState(false);
  async function save() {
    setBusy(true);
    const body = { content: content.trim(), audience };
    if (await attempt(() => putFeedPost(post.id, body))) { patchPost(post.id, body); toast("글을 고쳤어요"); onClose(); }
    else setBusy(false);
  }
  return (
    <>
      <LeaveGuard now={[content, audience]} from={[post.content, post.audience]} />
      <Sheet title="글 고치기" onClose={onClose} action={<Button variant="danger" disabled={busy} onClick={save}>저장하기</Button>}>
        <textarea className={s.edit} aria-label="글" placeholder="어떤 사진인지 적어 보세요" maxLength={2000} rows={3} value={content} onChange={(e) => setContent(e.target.value)} />
        {post.author.official ? null : <AudiencePicker value={audience} onChange={setAudience} />}
      </Sheet>
    </>
  );
}

/** 올린 학생이나 단체와 점 세 개. 지우거나 차단하면 onGone을 부른다 */
export function PostHead({ post, onGone }: { post: FeedPost; onGone?: () => void }) {
  const [editing, setEditing] = useState(false), { author } = post;
  return (
    <header className={s.by}>
      <Link href={authorPath(author)} className={s.byLink}>
        <AuthorFace author={author} size={36} />
        <span><b><AuthorName author={author} /></b><small>{[author.major, ago(post.createdAt)].filter(Boolean).join(" · ")}{post.audience === "FRIENDS" ? <> · <OnlyFriends /></> : null}</small></span>
      </Link>
      <ContentMenu target={{ kind: "feedPosts", id: post.id }} mine={post.mine} anonymous={false} official={!!author.official} onEdit={() => setEditing(true)} onGone={() => { onGone?.(); markGone(post.mine ? post.id : author.memberId); }} />
      {editing ? <EditSheet post={post} onClose={() => setEditing(false)} /> : null}
    </header>
  );
}

/** 옆으로 넘기는 사진들. at은 보이는 사진의 차례다. href가 있으면 사진을 눌러 글을 연다 */
export function Photos({ post, at, onAt, href, lazy }: { post: FeedPost; at: number; onAt: (at: number) => void; href?: string; lazy?: boolean }) {
  const track = useRef<HTMLUListElement>(null), timer = useRef<ReturnType<typeof setTimeout>>(undefined), { photos, author } = post;
  // 단추나 단축키로 바꾼 자리로 옮긴다. 손으로 밀어서 이미 그 자리면 그대로다
  useEffect(() => {
    const el = track.current;
    if (el && Math.round(el.scrollLeft / el.clientWidth) !== at) el.scrollTo({ left: at * el.clientWidth });
  }, [at]);
  // 옮겨 가는 도중의 자리로 되돌아가지 않게, 멈춘 뒤에 몇 번째인지 본다(scrollend가 없는 브라우저가 있다)
  function settle({ currentTarget: el }: React.UIEvent<HTMLUListElement>) {
    clearTimeout(timer.current);
    timer.current = setTimeout(() => onAt(Math.round(el.scrollLeft / el.clientWidth)), 120);
  }
  return (
    <div className={s.photos} style={{ "--ratio": ratioOf(post.ratio) } as React.CSSProperties}>
      <ul ref={track} onScroll={settle}>
        {photos.map((it, i) => {
          const photo = <Photo photo={it} lazy={lazy} alt={`${authorLabel(author)}의 사진${photos.length > 1 ? ` ${i + 1}` : ""}`} />;
          return <li key={it.id}>{href ? <Link href={href} scroll={false} tabIndex={i === at ? undefined : -1} onClick={(e) => e.currentTarget.focus({ preventScroll: true })}>{photo}</Link> : photo}</li>;
        })}
      </ul>
      {photos.length > 1 ? (
        <>
          <span className={s.count} aria-label={`사진 ${photos.length}장 중 ${at + 1}번째`}>{at + 1}/{photos.length}</span>
          {at > 0 ? <button type="button" className={`${s.arrow} ${s.left}`} aria-label="이전 사진" onClick={() => onAt(at - 1)}><Icon name="next" /></button> : null}
          {at < photos.length - 1 ? <button type="button" className={s.arrow} aria-label="다음 사진" onClick={() => onAt(at + 1)}><Icon name="next" /></button> : null}
        </>
      ) : null}
    </div>
  );
}

/** 글 아래에 두는, 실제로 올린 학생 */
export const PostUploader = ({ post }: { post: FeedPost }) => <UploadedBy uploader={post.uploader} />;

/** 좋아요, 댓글, 저장. 좋아요와 저장은 바로 바뀌고 요청이 실패하면 되돌린다. onComment가 없으면 댓글은 글로 가는 링크다 */
export function PostActions({ post, at, onComment }: { post: FeedPost; at: number; onComment?: () => void }) {
  const busy = useRef(false);
  async function toggle(e: React.MouseEvent<HTMLButtonElement>, next: Partial<FeedPost>, before: Partial<FeedPost>, send: () => Promise<unknown>) {
    playHit(e.currentTarget);
    if (busy.current) return;
    busy.current = true;
    patchPost(post.id, next);
    if (!(await attempt(send))) patchPost(post.id, before);
    busy.current = false;
  }
  const { id, liked, saved, likeCount, commentCount } = post;
  const comment = <><Icon name="chat" />{commentCount}</>, commentLabel = `댓글 ${commentCount}개 보기`;
  return (
    <div className={s.acts}>
      <button type="button" className="hit" aria-pressed={liked} aria-label={`좋아요 ${likeCount}개`} onClick={(e) => toggle(e, { liked: !liked, likeCount: likeCount + (liked ? -1 : 1) }, { liked, likeCount }, () => setLike({ kind: "feedPosts", id }, !liked))}><Icon name="heart" size={26} />{likeCount}</button>
      {onComment ? <button type="button" aria-label="댓글 쓰기" onClick={onComment}>{comment}</button> : <Link href={`/community/feed/${id}`} scroll={false} aria-label={commentLabel} onClick={(e) => e.currentTarget.focus({ preventScroll: true })}>{comment}</Link>}
      {post.photos.length > 1 ? <span className={s.dots} aria-hidden="true">{post.photos.map((it, i) => <i key={it.id} data-on={i === at ? "" : undefined} />)}</span> : null}
      <button type="button" className={`hit ${s.keep}`} aria-pressed={saved} aria-label={saved ? "저장했어요. 누르면 저장을 풀어요" : "저장하기"} onClick={(e) => toggle(e, { saved: !saved }, { saved }, () => setFeedSave(id, !saved))}><Icon name="bookmark" size={25} /></button>
    </div>
  );
}
