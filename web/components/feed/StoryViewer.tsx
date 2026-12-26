"use client";

import { useCallback, useEffect, useRef, useState } from "react";
import { FEED } from "@/app/(app)/community/service";
import Link from "next/link";
import { Avatar } from "@/components/Avatar";
import { useGoBack } from "@/components/BackLink";
import { Button } from "@/components/Button";
import { ContentMenu } from "@/components/community/ContentMenu";
import { Sheet } from "@/components/community/Sheet";
import { Icon } from "@/components/Icon";
import { AuthorFace, AuthorName, UploadedBy } from "@/components/official/Author";
import { getStories, getStoryViewers, replyStory, viewStory, type Story, type StoryGroup } from "@/lib/api";
import { ago, attempt } from "@/lib/community";
import { markGone, markSeen, settleStories, useChanges, useKeys } from "@/lib/feed";
import { useKept } from "@/lib/kept";
import { authorLabel, authorPath } from "@/lib/official";
import { toast } from "@/lib/toast";
import { useLoad } from "@/lib/useLoad";
import s from "./feed.module.css";
import { Overlay } from "./Overlay";
import { Photo } from "./Photo";
import { OnlyFriends } from "./PostParts";

/** 이만큼 누르고 있으면 넘기지 않고 멈춘 것으로 본다 */
const HOLD_MS = 300;
/** 아직 안 본 첫 스토리. 다 봤으면 처음부터 */
const startOf = ({ stories }: StoryGroup) => Math.max(stories.findIndex((it) => !it.seen), 0);
/** 단체의 것이 아닌 내 스토리 */
const isMyOwn = ({ mine, author }: StoryGroup) => mine && !author.official;
const nameOf = (group: StoryGroup) => (isMyOwn(group) ? "내" : `${authorLabel(group.author)}의`);
const load = () => getStories().then((groups) => { settleStories(groups); return groups; });

/** 친구의 스토리에 답장하는 칸. 보내면 친구와의 채팅에 남는다 */
function Reply({ story, onTyping }: { story: Story; onTyping: (typing: boolean) => void }) {
  const [text, setText] = useKept(`reply ${story.id}`, ""), [busy, setBusy] = useState(false);
  // 보냈는지 모른 채 다시 보내도 한 번만 남게 같은 번호를 쓴다
  const [messageId, setMessageId] = useState(() => crypto.randomUUID());
  async function send(e: React.FormEvent<HTMLFormElement>) {
    e.preventDefault();
    const input = e.currentTarget.querySelector("input");
    if (!text.trim() || busy) return;
    setBusy(true);
    if (await attempt(() => replyStory(story.id, { clientMessageId: messageId, content: text }))) {
      setText("");
      setMessageId(crypto.randomUUID());
      toast("답장을 보냈어요");
      input?.blur();
    }
    setBusy(false);
  }
  return (
    <form className={s.reply} onSubmit={send}>
      <input aria-label="답장" placeholder="답장을 적어 보세요" maxLength={900} autoComplete="off" value={text} onChange={(e) => { setText(e.target.value); onTyping(true); }} onFocus={() => onTyping(true)} onBlur={() => onTyping(text.trim() !== "")} />
      {text.trim() ? <button type="submit" disabled={busy}>보내기</button> : null}
    </form>
  );
}

/** 내 스토리나 내가 맡은 단체의 스토리를 본 학생 */
function Viewers({ id, official, onToggle }: { id: string; official: boolean; onToggle: (open: boolean) => void }) {
  const { value } = useLoad(useCallback(() => getStoryViewers(id), [id])), [open, setOpen] = useState(false);
  const toggle = (next: boolean) => { setOpen(next); onToggle(next); };
  if (!value) return null;
  if (!value.length) return <p className={s.viewers}>본 사람이 여기에 모여요</p>;
  return (
    <>
      <button type="button" className={s.viewers} aria-haspopup="dialog" onClick={() => toggle(true)}><span aria-hidden="true">{value.slice(0, 3).map(({ member }) => <Avatar key={member.memberId} code={member.avatar} size={28} />)}</span>{value.length}명이 봤어요</button>
      {open ? (
        <Sheet className={s.viewerSheet} title={`${value.length}명이 봤어요`} desc={official ? "본 사람은 운영자에게만 보여요." : "본 사람은 나만 볼 수 있어요."} onClose={() => toggle(false)}>
          <ul className={s.viewerList}>{value.map(({ member, viewedAt }) => <li key={member.memberId}><Avatar code={member.avatar} size={40} /><span>{member.name}<small>{member.major}</small></span><small>{ago(viewedAt)}</small></li>)}</ul>
        </Sheet>
      ) : null}
    </>
  );
}

function Player({ found, first, story: firstStory, onClose }: { found: StoryGroup[]; first: number; /** 먼저 볼 스토리의 자리 */ story: number; onClose: () => void }) {
  const groups = useChanges().liveStories(found), root = useRef<HTMLDivElement>(null);
  const [at, setAt] = useState({ group: first, story: firstStory });
  const [stopped, setStopped] = useState(false), [held, setHeld] = useState(false), [busy, setBusy] = useState(false), [hidden, setHidden] = useState(false), [ready, setReady] = useState("");
  const pressedAt = useRef(0);
  const group = groups[at.group], story = group?.stories[at.story], unseen = !!story && !group.mine && !story.seen;
  const paused = stopped || held || busy || hidden || ready !== story?.id;

  useEffect(() => {
    const look = () => setHidden(document.visibilityState !== "visible");
    look();
    document.addEventListener("visibilitychange", look);
    return () => document.removeEventListener("visibilitychange", look);
  }, []);
  const id = story?.id;
  // 본 것으로 남기지 못해도 보는 데 지장이 없어 알리지 않는다
  useEffect(() => { if (id && unseen && !hidden) viewStory(id).then(() => markSeen(id), () => {}); }, [id, unseen, hidden]);

  const toGroup = (index: number) => (groups[index] ? (setBusy(false), setAt({ group: index, story: startOf(groups[index]) })) : onClose());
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
  const press = (action: () => void) => ({
    // 마우스로 눌러도 스페이스로 멈출 수 있게 초점을 가져가지 않는다
    onMouseDown: (e: React.MouseEvent) => e.preventDefault(),
    onClick: (e: React.MouseEvent) => { if (e.detail === 0 || e.timeStamp - pressedAt.current < HOLD_MS) action(); },
  });
  const neighbor = (index: number, side: string) => {
    const it = groups[index];
    if (!it) return null;
    const { author, stories } = it;
    return <button type="button" className={`${s.neighbor} ${side}`} aria-label={`${nameOf(it)} 스토리로 가기`} onClick={() => toGroup(index)}><Photo key={author.memberId} photo={stories[startOf(it)].photo} alt="" /><span><AuthorFace author={author} size={56} />{isMyOwn(it) ? "내 스토리" : author.name}</span></button>;
  };
  const own = isMyOwn(group), official = !!group.author.official, name = own ? "내 스토리" : group.author.name;
  return (
    <div ref={root} className={s.stage}>
      {neighbor(at.group - 1, s.left)}
      <div className={s.story}>
        <div className={s.frame} onContextMenu={(e) => e.preventDefault()} onPointerDown={(e) => { pressedAt.current = e.timeStamp; if (!(e.target as Element).closest(`.${s.top}`)) setHeld(true); }} onPointerUp={() => setHeld(false)} onPointerCancel={() => setHeld(false)} onPointerLeave={() => setHeld(false)}>
          <Photo key={story.id} photo={story.photo} alt={story.content ? "" : `${name} 사진`} lazy={false} onReady={() => setReady(story.id)} />
          <div className={s.top}>
            <div className={s.bars} aria-hidden="true">{group.stories.map((it, i) => <i key={it.id} data-done={i < at.story ? "" : undefined}>{i === at.story ? <b key={story.id} style={{ animationPlayState: paused ? "paused" : "running" }} onAnimationEnd={next} /> : null}</i>)}</div>
            <div className={s.teller}>
              <AuthorFace author={group.author} size={36} />
              <p role="status"><b>{own ? name : <AuthorName author={group.author} />}<span className={s.unseen}> 스토리 {group.stories.length}개 중 {at.story + 1}번째</span></b><small>{ago(story.createdAt)}{story.audience === "FRIENDS" ? <> · <OnlyFriends /></> : null}</small></p>
              <ContentMenu key={story.id} target={{ kind: "stories", id: story.id }} mine={group.mine} anonymous={false} official={official} onGone={drop} onToggle={setBusy} />
              <button type="button" aria-label={stopped ? "이어 보기" : "멈추기"} onMouseDown={(e) => e.preventDefault()} onClick={() => setStopped(!stopped)}><Icon name={stopped ? "play" : "pause"} /></button>
            </div>
          </div>
          {story.content ? <p className={s.say2}>{story.content}</p> : null}
          {at.group > 0 || at.story > 0 ? <button type="button" className={`${s.arrow} ${s.left}`} aria-label="이전 스토리" {...press(before)}><Icon name="next" /></button> : null}
          <button type="button" className={s.arrow} aria-label="다음 스토리" {...press(next)}><Icon name="next" /></button>
        </div>
        <div className={s.foot}>{group.mine ? <Viewers key={story.id} id={story.id} official={official} onToggle={setBusy} /> : group.friend ? <Reply key={story.id} story={story} onTyping={setBusy} /> : null}{official ? <Link href={authorPath(group.author)} className={s.toProfile}>프로필 보기</Link> : null}</div>
        <UploadedBy uploader={story.uploader} />
      </div>
      {neighbor(at.group + 1, "")}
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
      <button type="button" className={s.close} aria-label="닫기" onClick={goBack}><Icon name="no" size={28} /></button>
      {value && start >= 0 ? <Player found={value} first={first} story={start} onClose={goBack} />
        : value ? <div className={s.notice}><p>지금은 볼 수 없는 스토리예요.<br />스토리는 24시간 동안만 보여요.</p><Button onClick={goBack}>뒤로 가기</Button></div>
          : error ? <div className={s.notice} role="alert"><p>스토리를 불러오지 못했어요. {error}</p><Button onClick={retry}>다시 시도하기</Button></div>
            : <p className={s.notice} role="status">불러오고 있어요</p>}
    </Overlay>
  );
}
