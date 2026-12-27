"use client";

import Link from "next/link";
import { useEffect, useRef, useState, type ComponentProps, type CSSProperties } from "react";
import { Button } from "@/components/Button";
import { ContentMenu } from "@/components/community/ContentMenu";
import { Sheet } from "@/components/community/Sheet";
import { Icon, playHit } from "@/components/Icon";
import { LeaveGuard } from "@/components/LeaveGuard";
import { AuthorFace, AuthorName, UploadedBy } from "@/components/official/Author";
import { putFeedPost, setFeedSave, setLike, type FeedMember, type FeedPost } from "@/lib/api";
import { ago, attempt } from "@/lib/community";
import { markGone, patchPost, ratioOf } from "@/lib/feed";
import { authorLabel, authorPath } from "@/lib/official";
import { toast } from "@/lib/toast";
import { AudiencePicker } from "./AudiencePicker";
import s from "./feed.module.css";
import { Glyph } from "./Glyph";
import { Photo } from "./Photo";
import { SendSheet } from "./SendSheet";

export const OnlyFriends = () => <em className={s.only}><Icon name="people" size={14} />친구에게만</em>;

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

/** 동그란 얼굴. 학생의 캐릭터는 귀퉁이가 잘리지 않게 원 안에 작게 담는다 */
export const Face = ({ author, size }: { author: FeedMember; size: number }) => <span className={s.face} style={{ width: size, height: size }}><AuthorFace author={author} size={author.official ? size : Math.round(size * 0.68)} /></span>;

/** 피드 모양의 점 세 개. 넓은 화면은 가운데 창, 휴대폰은 단추 아래의 작은 판이다 */
export const FeedMenu = (props: ComponentProps<typeof ContentMenu>) => <ContentMenu {...props} look={(step) => (step === "menu" ? `${s.menu} ${s.pick}` : s.menu)} icon={<Glyph name="more" />} />;

/** "5시간 전"을 이름 옆에 짧게 적는다 */
export const shortAgo = (iso: string) => ago(iso).replace(/ 전$/, "");

/** 올린 학생이나 단체와 점 세 개. 지우거나 차단하면 onGone을 부른다 */
export function PostHead({ post, onGone }: { post: FeedPost; onGone?: () => void }) {
  const [editing, setEditing] = useState(false), { author } = post;
  return (
    <header className={s.by}>
      <Link href={authorPath(author)} className={s.byLink}>
        <Face author={author} size={32} />
        <span><b><AuthorName author={author} /></b><small className={s.when}> • {shortAgo(post.createdAt)}</small>{post.audience === "FRIENDS" ? <OnlyFriends /> : null}</span>
      </Link>
      <FeedMenu target={{ kind: "feedPosts", id: post.id }} mine={post.mine} anonymous={false} official={!!author.official} onEdit={() => setEditing(true)} onGone={() => { onGone?.(); markGone(post.mine ? post.id : author.memberId); }} />
      {editing ? <EditSheet post={post} onClose={() => setEditing(false)} /> : null}
    </header>
  );
}

/** 좋아요와 저장을 바꾼다. 바로 바뀌고 요청이 실패하면 되돌린다 */
function useToggle(post: FeedPost) {
  const busy = useRef(false), { id, liked, saved, likeCount } = post;
  async function toggle(next: Partial<FeedPost>, before: Partial<FeedPost>, send: () => Promise<unknown>) {
    if (busy.current) return;
    busy.current = true;
    patchPost(id, next);
    if (!(await attempt(send))) patchPost(id, before);
    busy.current = false;
  }
  return {
    like: () => toggle({ liked: !liked, likeCount: likeCount + (liked ? -1 : 1) }, { liked, likeCount }, () => setLike({ kind: "feedPosts", id }, !liked)),
    save: () => toggle({ saved: !saved }, { saved }, () => setFeedSave(id, !saved)),
  };
}

const DOUBLE_MS = 300;

/** 옆으로 넘기는 사진들과 그 아래의 점. at은 보이는 사진의 차례다. 두 번 누르면 좋아요를 하고, 이미 했으면 그대로 둔다 */
export function Photos({ post, at, onAt, lazy }: { post: FeedPost; at: number; onAt: (at: number) => void; lazy?: boolean }) {
  const track = useRef<HTMLUListElement>(null), timer = useRef<ReturnType<typeof setTimeout>>(undefined), tapped = useRef(0), { photos, author } = post;
  const [burst, setBurst] = useState(0), { like } = useToggle(post);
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
  function tap(e: React.MouseEvent) {
    const again = e.timeStamp - tapped.current < DOUBLE_MS;
    tapped.current = again ? 0 : e.timeStamp;
    if (!again) return;
    setBurst(burst + 1);
    if (!post.liked) void like();
  }
  return (
    <div className={s.album}>
      <div className={s.photos} style={{ "--ratio": ratioOf(post.ratio) } as CSSProperties}>
        <ul ref={track} onScroll={settle} onClick={tap}>
          {photos.map((it, i) => <li key={it.id}><Photo photo={it} lazy={lazy} alt={`${authorLabel(author)}의 사진${photos.length > 1 ? ` ${i + 1}` : ""}`} /></li>)}
        </ul>
        {burst ? <span key={burst} className={s.burst} onAnimationEnd={() => setBurst(0)}><Glyph name="heart" size={96} /></span> : null}
        {photos.length > 1 ? (
          <>
            <span className={s.unseen} role="status">사진 {photos.length}장 중 {at + 1}번째</span>
            {at > 0 ? <button type="button" className={`${s.arrow} ${s.left}`} aria-label="이전 사진" onClick={() => onAt(at - 1)}><Icon name="next" /></button> : null}
            {at < photos.length - 1 ? <button type="button" className={s.arrow} aria-label="다음 사진" onClick={() => onAt(at + 1)}><Icon name="next" /></button> : null}
          </>
        ) : null}
      </div>
      {photos.length > 1 ? <span className={s.dots} aria-hidden="true">{photos.map((it, i) => <i key={it.id} data-on={i === at ? "" : undefined} />)}</span> : null}
    </div>
  );
}

/** 글 아래에 두는, 실제로 올린 학생 */
export const PostUploader = ({ post }: { post: FeedPost }) => <UploadedBy uploader={post.uploader} />;

/** 댓글까지 펼친 글의 주소. 휴대폰에서는 댓글만 보인다 */
export const commentsPath = (id: string) => `/community/feed/${id}?comments=1`;

/** 좋아요, 댓글, 보내기, 저장. onComment가 없으면 댓글은 글로 가는 링크다 */
export function PostActions({ post, onComment }: { post: FeedPost; onComment?: () => void }) {
  const { like, save } = useToggle(post), { liked, saved, likeCount, commentCount } = post, [sending, setSending] = useState(false);
  const comment = <><Glyph name="comment" />{commentCount ? <span>{commentCount}</span> : null}</>;
  return (
    <>
    <div className={s.acts}>
      <button type="button" aria-pressed={liked} aria-label={`좋아요 ${likeCount}개`} onClick={(e) => { playHit(e.currentTarget); void like(); }}><Glyph name="heart" />{likeCount ? <span>{likeCount}</span> : null}</button>
      {onComment ? <button type="button" aria-label="댓글 쓰기" onClick={onComment}>{comment}</button> : <Link href={commentsPath(post.id)} scroll={false} aria-label={`댓글 ${commentCount}개 보기`} onClick={(e) => e.currentTarget.focus({ preventScroll: true })}>{comment}</Link>}
      <button type="button" aria-label="보내기" aria-haspopup="dialog" onClick={(e) => { e.currentTarget.focus({ preventScroll: true }); setSending(true); }}><Glyph name="plane" /></button>
      <button type="button" className={s.keep} aria-pressed={saved} aria-label={saved ? "저장했어요. 누르면 저장을 풀어요" : "저장하기"} onClick={(e) => { playHit(e.currentTarget); void save(); }}><Glyph name="bookmark" /></button>
    </div>
    {sending ? <SendSheet target={{ kind: "feedPosts", id: post.id }} path={`/community/feed/${post.id}`} friendsOnly={post.audience === "FRIENDS"} onClose={() => setSending(false)} /> : null}
    </>
  );
}

const SHORT = 45;

/** 이름과 이어지는 글. 길거나 줄이 바뀌면 앞만 보이고 "더 보기"로 편다 */
export function Caption({ post: { author, content } }: { post: FeedPost }) {
  const [open, setOpen] = useState(false), line = content.split("\n")[0], short = line.length > SHORT ? line.slice(0, SHORT) : line;
  if (!content) return null;
  const folded = !open && short !== content;
  return <p className={s.text}><b>{author.name}</b> {folded ? <>{short.replace(/[.\s]+$/, "")}... <button type="button" onClick={() => setOpen(true)}>더 보기</button></> : content}</p>;
}
