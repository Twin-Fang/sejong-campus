"use client";

import { useMediaQuery } from "@mantine/hooks";
import { useCallback, useEffect, useRef, useState, type CSSProperties } from "react";
import { FEED } from "@/app/(app)/community/service";
import Link from "next/link";
import { Avatar } from "@/components/Avatar";
import { useGoBack } from "@/components/BackLink";
import { Button } from "@/components/Button";
import { Sheet } from "@/components/community/Sheet";
import { Icon, playHit } from "@/components/Icon";
import { AuthorName, UploadedBy } from "@/components/official/Author";
import { getStories, getStoryViewers, replyStory, setLike, viewStory, type Story, type StoryGroup, type StorySticker } from "@/lib/api";
import { ago, attempt } from "@/lib/community";
import { markGone, markSeen, settleStories, useChanges, useFresh, useKeys } from "@/lib/feed";
import { useKept } from "@/lib/kept";
import { authorLabel, authorPath } from "@/lib/official";
import { toast } from "@/lib/toast";
import { useLoad } from "@/lib/useLoad";
import s from "./feed.module.css";
import { Glyph } from "./Glyph";
import { Overlay } from "./Overlay";
import { Photo } from "./Photo";
import { Face, FeedMenu, OnlyFriends, shortAgo } from "./PostParts";
import { SendSheet } from "./SendSheet";
import { StickerLayer, StickerResults } from "./StoryAnswers";

/** 이만큼 누르고 있으면 넘기지 않고 멈춘 것으로 본다 */
const HOLD_MS = 300;
/** 아직 안 본 첫 스토리. 다 봤으면 처음부터 */
const startOf = ({ stories }: StoryGroup) => Math.max(stories.findIndex((it) => !it.seen), 0);
/** 단체의 것이 아닌 내 스토리 */
const isMyOwn = ({ mine, author }: StoryGroup) => mine && !author.official;
const nameOf = (group: StoryGroup) => (isMyOwn(group) ? "내" : `${authorLabel(group.author)}의`);
const load = () => getStories().then((groups) => { settleStories(groups); return groups; });

/** 빠른 공감으로 보내는 글자 */
const QUICK = ["😂", "😮", "😍", "😢", "👏", "🔥", "🎉", "💯"];

/** 친구의 스토리에 답장하는 칸. 보내면 친구와의 채팅에 남는다. 칸을 누르면 사진 위에 빠른 공감이 나온다 */
function Reply({ story, name, onTyping }: { story: Story; name: string; onTyping: (typing: boolean) => void }) {
  const input = useRef<HTMLInputElement>(null), phone = useMediaQuery("(max-width: 760px)");
  const [text, setText] = useKept(`reply ${story.id}`, ""), [busy, setBusy] = useState(false), [focused, setFocused] = useState(false);
  // 보냈는지 모른 채 다시 보내도 한 번만 남게 같은 번호를 쓴다
  const [messageId, setMessageId] = useState(() => crypto.randomUUID());
  async function send(content: string) {
    if (!content.trim() || busy) return;
    setBusy(true);
    if (await attempt(() => replyStory(story.id, { clientMessageId: messageId, content }))) {
      setText("");
      setMessageId(crypto.randomUUID());
      toast("답장을 보냈어요");
      input.current?.blur();
      onTyping(false);
    }
    setBusy(false);
  }
  return (
    <form className={s.reply} onSubmit={(e) => { e.preventDefault(); void send(text); }} onFocus={() => { setFocused(true); onTyping(true); }} onBlur={(e) => { if (e.currentTarget.contains(e.relatedTarget)) return; setFocused(false); onTyping(text.trim() !== ""); }}>
      {focused ? (
        <div className={s.quick}>
          {text ? null : <div role="group" aria-label="빠른 공감"><b aria-hidden="true">빠른 공감</b>{QUICK.map((it) => <button key={it} type="button" disabled={busy} aria-label={`${it} 보내기`} onMouseDown={(e) => e.preventDefault()} onClick={() => void send(it)}>{it}</button>)}</div>}
        </div>
      ) : null}
      <input ref={input} aria-label="답장" placeholder={phone ? "메시지 보내기" : `${name}님에게 답장하기...`} maxLength={900} autoComplete="off" value={text} onChange={(e) => { setText(e.target.value); onTyping(true); }} />
      {text.trim() ? <button type="submit" disabled={busy}>보내기</button> : null}
    </form>
  );
}

/** 내 스토리나 내가 맡은 단체의 스토리를 본 학생과, 스티커에 온 답 */
function Viewers({ story: { id, stickers }, official, open, onToggle, onSticker }: { story: Story; official: boolean; open: boolean; onToggle: (open: boolean) => void; onSticker: (id: string, next: StorySticker) => void }) {
  const [round, setRound] = useState(0), { value, retry } = useFresh(useCallback(() => getStoryViewers(id), [id]));
  const asked = stickers.filter((it) => it.type !== "MENTION" && it.type !== "LINK");
  /** 답을 지우거나 차단하면 다른 스티커의 답과 본 사람도 바뀌어 모두 다시 받는다 */
  function again() {
    setRound(round + 1);
    retry();
    getStories().then((groups) => groups.flatMap((it) => it.stories).find((it) => it.id === id)?.stickers.forEach((it) => onSticker(it.id, it)), () => {});
  }
  if (!value) return null;
  if (!value.length && !asked.length) return <p className={s.viewers}>본 사람이 여기에 모여요</p>;
  return (
    <>
      <button type="button" className={s.viewers} aria-haspopup="dialog" onClick={() => onToggle(true)}><span aria-hidden="true">{value.slice(0, 3).map(({ member }) => <Avatar key={member.memberId} code={member.avatar} photo={member.photoUrl} size={28} />)}</span>{value.length ? `${value.length}명이 봤어요` : "답 보기"}</button>
      {open ? (
        <Sheet className={s.viewerSheet} title={value.length ? `${value.length}명이 봤어요` : "아직 본 사람이 없어요"} desc={official ? "본 사람과 답은 운영자에게만 보여요." : "본 사람과 답은 나만 볼 수 있어요."} onClose={() => onToggle(false)}
          form={<div className={s.results}>
            {asked.map((it) => <StickerResults key={`${it.id} ${round}`} storyId={id} sticker={it} onGone={again} />)}
            {asked.length && value.length ? <h3 className={s.resultTitle}>본 사람</h3> : null}
            <ul className={s.viewerList}>{value.map(({ member, viewedAt, liked }) => <li key={member.memberId}><i><Face author={member} size={40} />{liked ? <b role="img" aria-label="좋아요를 눌렀어요"><Glyph name="heart" size={12} /></b> : null}</i><span>{member.name}<small>{member.major}</small></span><small>{ago(viewedAt)}</small></li>)}</ul>
          </div>} />
      ) : null}
    </>
  );
}

function Player({ found, first, story: firstStory, onClose }: { found: StoryGroup[]; first: number; /** 먼저 볼 스토리의 자리 */ story: number; onClose: () => void }) {
  const groups = useChanges().liveStories(found), root = useRef<HTMLDivElement>(null);
  const [at, setAt] = useState({ group: first, story: firstStory });
  const [stopped, setStopped] = useState(false), [held, setHeld] = useState(false), [busy, setBusy] = useState(false), [hidden, setHidden] = useState(false), [ready, setReady] = useState("");
  // 바꾼 것만 담는다. 다른 스토리를 보고 돌아와도 남는다
  const [likes, setLikes] = useState<Record<string, boolean>>({}), liking = useRef(false), [sending, setSending] = useState(false);
  const pressedAt = useRef(0), [changed, setChanged] = useState<Record<string, StorySticker | null>>({}), [listing, setListing] = useState(false);
  const group = groups[at.group], now = group?.stories[at.story], unseen = !!now && !group.mine && !now.seen;
  const story = now && { ...now, stickers: now.stickers.flatMap((it) => changed[it.id] === undefined ? [it] : changed[it.id] ?? []) };
  const paused = stopped || held || busy || hidden || sending || listing || ready !== story?.id;

  useEffect(() => {
    const look = () => setHidden(document.visibilityState !== "visible");
    look();
    document.addEventListener("visibilitychange", look);
    return () => document.removeEventListener("visibilitychange", look);
  }, []);
  const id = story?.id;
  // 본 것으로 남기지 못해도 보는 데 지장이 없어 알리지 않는다
  useEffect(() => { if (id && unseen && !hidden) viewStory(id).then(() => markSeen(id), () => {}); }, [id, unseen, hidden]);

  const toGroup = (index: number) => (groups[index] ? (setBusy(false), setListing(false), setAt({ group: index, story: startOf(groups[index]) })) : onClose());
  const next = () => (at.story + 1 < group.stories.length ? setAt({ ...at, story: at.story + 1 }) : toGroup(at.group + 1));
  const before = () => { if (at.story > 0) setAt({ ...at, story: at.story - 1 }); else if (at.group > 0) toGroup(at.group - 1); };
  useKeys(root, (e) => {
    if (e.key === "ArrowRight") next();
    else if (e.key === "ArrowLeft") before();
    // 단추에 초점이 있으면 스페이스는 그 단추를 누른다
    else if (e.key === " " && !(e.target as Element).closest("button, a")) setStopped(!stopped);
    else return;
    e.preventDefault();
  });
  if (!story) return null;

  /** 지운 스토리나 차단한 학생이 빠진 자리에는 그다음 것이 온다 */
  function drop() {
    const left = group.mine ? group.stories.length - 1 : 0;
    if (left > at.story) setAt({ ...at });
    else if (groups[at.group + 1]) setAt({ group: left ? at.group + 1 : at.group, story: 0 });
    else onClose();
    markGone(group.mine ? story.id : group.author.memberId);
  }
  const liked = likes[story.id] ?? story.liked;
  /** 바로 바뀌고 요청이 실패하면 되돌린다 */
  async function like() {
    if (liking.current) return;
    liking.current = true;
    const mark = (on: boolean) => setLikes((now) => ({ ...now, [story.id]: on }));
    mark(!liked);
    if (!(await attempt(() => setLike({ kind: "stories", id: story.id }, !liked)))) mark(liked);
    liking.current = false;
  }
  const press = (action: () => void) => ({
    // 마우스로 눌러도 스페이스로 멈출 수 있게 초점을 가져가지 않는다
    onMouseDown: (e: React.MouseEvent) => e.preventDefault(),
    onClick: (e: React.MouseEvent) => { if (e.detail === 0 || e.timeStamp - pressedAt.current < HOLD_MS) action(); },
  });
  /** 옆에 미리 보이는 학생. 왼쪽과 오른쪽에 둘씩 둔다 */
  const neighbor = (step: number) => {
    const index = at.group + step, it = groups[index];
    if (!it) return null;
    const { author, stories, seen } = it, shown = stories[startOf(it)];
    return <button type="button" key={author.memberId} className={s.neighbor} style={{ "--side": Math.sign(step), "--far": Math.abs(step) - 1 } as CSSProperties} aria-label={`${nameOf(it)} 스토리로 가기`} onClick={() => toGroup(index)}><Photo photo={shown.photo} alt="" /><span><span className={s.ring} data-seen={seen || it.mine ? "" : undefined}><Face author={author} size={56} /></span><b>{isMyOwn(it) ? "내 스토리" : author.name}</b><small>{shortAgo(shown.createdAt)}</small></span></button>;
  };
  const own = isMyOwn(group), official = !!group.author.official, name = own ? "내 스토리" : group.author.name;
  return (
    <div ref={root} className={s.stage}>
      {[-2, -1, 1, 2].map(neighbor)}
      <div className={s.story}>
        <div className={s.frame} onContextMenu={(e) => e.preventDefault()} onPointerDown={(e) => { pressedAt.current = e.timeStamp; if (!(e.target as Element).closest(`.${s.top}`)) setHeld(true); }} onPointerUp={() => setHeld(false)} onPointerCancel={() => setHeld(false)} onPointerLeave={() => setHeld(false)}>
          <Photo key={story.id} photo={story.photo} alt={story.content ? "" : `${name} 사진`} lazy={false} onReady={() => setReady(story.id)} />
          <div className={s.top}>
            <div className={s.bars} aria-hidden="true">{group.stories.map((it, i) => <i key={it.id} data-done={i < at.story ? "" : undefined}>{i === at.story ? <b key={story.id} style={{ animationPlayState: paused ? "paused" : "running" }} onAnimationEnd={next} /> : null}</i>)}</div>
            <div className={s.teller}>
              <Face author={group.author} size={32} />
              <p role="status"><b>{own ? name : <AuthorName author={group.author} />}<span className={s.unseen}> 스토리 {group.stories.length}개 중 {at.story + 1}번째</span></b><small>{shortAgo(story.createdAt)}</small>{story.audience === "FRIENDS" ? <OnlyFriends /> : null}</p>
              <button type="button" className={s.pause} aria-label={stopped ? "이어 보기" : "멈추기"} onMouseDown={(e) => e.preventDefault()} onClick={() => setStopped(!stopped)}><Glyph name={stopped ? "play" : "pause"} size={16} /></button>
              <FeedMenu key={story.id} target={{ kind: "stories", id: story.id }} mine={group.mine} anonymous={false} official={official} onGone={drop} onToggle={setBusy} />
              <button type="button" className={s.leave} aria-label="닫기" onClick={onClose}><Glyph name="close" /></button>
            </div>
          </div>
          {ready === story.id ? <StickerLayer key={`stickers ${story.id}`} story={story} author={group.author} mine={group.mine} onChange={(id, next) => setChanged((all) => ({ ...all, [id]: next }))} onBusy={setBusy} onResults={() => setListing(true)} /> : null}
          {story.content ? <p className={s.say2}>{story.content}</p> : null}
          {at.group > 0 || at.story > 0 ? <button type="button" className={`${s.arrow} ${s.left}`} aria-label="이전 스토리" {...press(before)}><Icon name="next" /></button> : null}
          <button type="button" className={s.arrow} aria-label="다음 스토리" {...press(next)}><Icon name="next" /></button>
        </div>
        <div className={s.foot}>{group.mine ? <Viewers key={story.id} story={story} official={official} open={listing} onToggle={setListing} onSticker={(id, next) => setChanged((all) => ({ ...all, [id]: next }))} /> : group.friend ? <Reply key={story.id} story={story} name={name} onTyping={setBusy} /> : null}{official ? <Link href={authorPath(group.author)} className={s.toProfile}>프로필 보기</Link> : null}
          <div className={s.react}>
            {group.mine ? null : <button type="button" aria-pressed={liked} aria-label="좋아요" onMouseDown={(e) => e.preventDefault()} onClick={(e) => { playHit(e.currentTarget); void like(); }}><Glyph name="heart" /></button>}
            <button type="button" aria-label="보내기" aria-haspopup="dialog" onClick={(e) => { e.currentTarget.focus(); setSending(true); }}><Glyph name="plane" /></button>
          </div>
        </div>
        <UploadedBy uploader={story.uploader} />
        {sending ? <SendSheet target={{ kind: "stories", id: story.id }} path={`/community/stories/${group.author.memberId}?story=${story.id}`} friendsOnly={story.audience === "FRIENDS"} onClose={() => setSending(false)} /> : null}
      </div>
    </div>
  );
}

/** 스토리 보기. 오른쪽과 왼쪽 화살표로 넘기고 스페이스로 멈추고 Esc로 닫는다. storyId가 있으면 그 스토리부터 보인다 */
export function StoryViewer({ memberId, storyId }: { memberId: string; storyId?: string }) {
  const goBack = useGoBack(FEED), { value, error, retry } = useLoad(load);
  const first = value?.findIndex((it) => it.author.memberId === memberId) ?? -1;
  const group = value?.[first], start = !group ? -1 : storyId ? group.stories.findIndex((it) => it.id === storyId) : startOf(group);
  return (
    <Overlay label="스토리" className={s.storyOver} onClose={goBack}>
      <button type="button" className={s.close} aria-label="닫기" onClick={goBack}><Glyph name="close" /></button>
      {value && start >= 0 ? <Player found={value} first={first} story={start} onClose={goBack} />
        : value ? <div className={s.notice}><p>지금은 볼 수 없는 스토리예요.<br />스토리는 24시간 동안만 보여요.</p><Button onClick={goBack}>뒤로 가기</Button></div>
          : error ? <div className={s.notice} role="alert"><p>스토리를 불러오지 못했어요. {error}</p><Button onClick={retry}>다시 시도하기</Button></div>
            : <p className={s.notice} role="status">불러오고 있어요</p>}
    </Overlay>
  );
}
