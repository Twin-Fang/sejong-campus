"use client";

/* eslint-disable @next/next/no-img-element -- 로그인한 참여자만 받는 사진이라 Next 이미지 서버를 거치지 않는다 */
import Link from "next/link";
import { useEffect, useLayoutEffect, useRef, useState, type ReactNode } from "react";
import { Sheet } from "@/components/community/Sheet";
import { Picker, Preview } from "@/components/emoticon/Picker";
import { Picture, Sent } from "@/components/emoticon/Sent";
import { GameCard } from "@/components/game/GameCard";
import { QuizCard } from "@/components/quiz/QuizCard";
import { Icon } from "@/components/Icon";
import { Logo } from "@/components/Logo";
import { Skeleton, THREE, Waiting } from "@/components/Skeleton";
import { LoadFailed, Missing } from "@/components/state/AppStates";
import { ApiError, type ChatMessage, type ChatParticipant, type ChatPin, type ChatReactionType, type ChatReply, type ChatRoom as Room, type Emoticon } from "@/lib/api";
import { ACCEPT_DOCUMENTS, MAX_BYTES, sizeLabel } from "@/lib/attachments";
import { chatDay, chatTime, noteOf, previewOf, replyOf, shortName } from "@/lib/chat";
import { reasonOf } from "@/lib/community";
import { addRecent } from "@/lib/emoticon";
import { GAMES } from "@/lib/game";
import { useKept } from "@/lib/kept";
import { splitUrls } from "@/lib/links";
import { useMe } from "@/lib/me";
import { toastError } from "@/lib/toast";
import type { ChatRoomState, Outgoing } from "@/lib/useChatRoom";
import { seoulTime } from "@/lib/when";
import { ChatFace, RoomFace } from "./ChatFace";
import { Documents, Photos } from "./Files";
import { Quote, StoryReply } from "./Quote";
import { actsOf, MessageMenu, ONLY_REACT, type Acts, type Spot } from "./MessageMenu";
import { SharedCard } from "./SharedCard";
import { Pinned } from "./Pinned";
import { Reactions, ReactorSheet } from "./Reactions";
import { RoomMenu } from "./RoomMenu";
import s from "./chat.module.css";

const MAX_PHOTOS = 5, MAX_DOCUMENTS = 5, LONG_PRESS_MS = 500, MAX_LENGTH = 1000, NEAR_PX = 80, OLDER_PX = 200, FOUND_MS = 1800;

/** 채팅방. top은 방 위에 붙는 이 서비스의 글 요약이고, leaveDesc는 나가면 어떻게 되는지 알리는 말이다. chat은 useChatRoom이 준다 */
export function ChatRoom({ chat, home, top, leaveDesc }: { chat: ChatRoomState; home: string; top?: ReactNode; leaveDesc: string }) {
  const { detail, error } = chat, [picked, setPicked] = useKept<ChatReply | null>("reply", null);
  if (error instanceof ApiError && (error.status === 404 || error.status === 400)) return <section className={s.room}><Missing title="채팅방을 찾지 못했어요" /></section>;
  if (error && !detail) return <section className={s.room}><LoadFailed title="채팅을 불러오지 못했어요" desc={reasonOf(error)} /></section>;
  if (!detail) return <section className={s.room} aria-busy="true"><Waiting><div className={s.top}><div className={s.title}><h2><Skeleton w="9em" /></h2></div></div><div className={s.log}>{THREE.map((i) => <p key={i} className={s.line}><Skeleton w="50%" h="31px" /></p>)}</div></Waiting></section>;
  const { room, participants, pin } = detail, { peer } = room;
  const other = peer === null ? undefined : participants.find((it) => it.id !== room.myParticipantId);
  const closed = room.closed ? "세종캠퍼스에서 닫은 채팅방이에요. 지난 대화는 볼 수 있어요." : peer === null ? "" : !other ? "상대가 채팅방에서 나갔어요. 지난 대화는 볼 수 있어요." : other.blocked ? "내가 차단한 학생이에요. 내 정보에서 차단을 풀면 다시 대화할 수 있어요." : "";
  const profile = !other?.blocked && room.peerMemberId ? `/members/${room.peerMemberId}` : null, face = <RoomFace room={room} size={40} />;
  // 답장을 적는 동안 숨기거나 차단한 메시지면 답장을 그만둔다
  const reply = picked && chat.messages.some((it) => it.id === picked.id && it.type === "MESSAGE") ? picked : null;
  const name = peer?.slice(peer.lastIndexOf(" ") + 1), about = peer?.slice(0, -(name?.length ?? 0)).trim();
  return (
    <section className={s.room} aria-label={peer ?? room.title}>
      <div className={s.top}>
        <Link href={home} className={s.back} aria-label="채팅 목록으로"><Icon name="left" /></Link>
        {profile ? <Link href={profile} className={s.face} aria-label={`${name} 님 프로필 보기`}>{face}</Link> : <span className={s.face}>{face}</span>}
        <div className={s.title} data-group={peer === null ? "" : undefined}>
          <h2>{peer === null ? room.title : about ? name : peer}</h2>
          {room.kind === "SUPPORT_GROUP" ? null : peer === null ? <p><Icon name="person" size={14} /><span>{room.memberCount}<span className={s.hidden}>명</span></span>{!top && room.label ? <small>{room.label}</small> : null}</p> : about ? <p>{about}</p> : null}
        </div>
        <RoomMenu chat={chat} detail={detail} about={peer !== null ? about || null : top ? null : room.label} home={home} leaveDesc={leaveDesc} />
      </div>
      {top}
      <Log chat={chat} room={room} pin={pin} participants={participants} profile={profile} onReply={closed ? undefined : (message) => setPicked(replyOf(message))} />
      {closed ? <p className={s.closed}>{closed}</p> : <Write room={room} reply={reply} onCancel={() => setPicked(null)} onSend={(content, files, documents, emoticon) => { chat.send(content, files, documents, reply, emoticon); setPicked(null); }} />}
    </section>
  );
}

function Log({ chat, room, pin, participants, profile, onReply }: { /** 1:1 방에서 상대의 프로필 주소 */ profile: string | null; /** 더 보낼 수 없는 방이면 없다 */ onReply?: (message: ChatMessage) => void; chat: ChatRoomState; room: Room; /** 고정한 공지. 대화 위에 떠 있다 */ pin: ChatPin | null; participants: ChatParticipant[] }) {
  const badges = new Map(participants.map((it) => [it.id, it.badge]));
  /** 아직 읽지 않은 사람 수. 보낸 사람과, 지금 보고 있는 나는 뺀다 */
  const unreadOf = ({ seq, senderId }: ChatMessage) => participants.filter((it) => it.lastReadSeq < seq && it.id !== senderId && it.id !== room.myParticipantId).length;
  const { messages, outgoing, hasOlder, loadOlder, loadUntil } = chat;
  const box = useRef<HTMLDivElement>(null), atEnd = useRef(true), before = useRef<{ first?: string; last?: string; sent: number; height: number }>({ sent: 0, height: 0 });
  const [unseen, setUnseen] = useState<ChatMessage | null>(null), [away, setAway] = useState(false), [picked, setPicked] = useState<{ message: ChatMessage; spot: Spot; acts: Acts } | null>(null), [asked, setAsked] = useState<string | null>(null);
  const first = messages[0]?.id, last = messages.at(-1)?.id, sent = outgoing.length;
  const reactors = messages.find((it) => it.id === asked && it.reactions.length);
  const toEnd = () => { const el = box.current; if (el) el.scrollTop = el.scrollHeight; };
  // 위에 이전 메시지가 붙으면 늘어난 만큼 내려 보던 자리를 지킨다. 맨 아래를 보고 있거나 내가 보냈으면 맨 아래로 간다
  useLayoutEffect(() => {
    const el = box.current, was = before.current;
    if (!el) return;
    if (atEnd.current || sent > was.sent) toEnd();
    else {
      if (first !== was.first) el.scrollTop += el.scrollHeight - was.height;
      const newest = messages.at(-1);
      if (last !== was.last && newest?.type === "MESSAGE") setUnseen(newest);
    }
    before.current = { first, last, sent, height: el.scrollHeight };
  }, [first, last, sent, messages]);
  // 글 요약이 늦게 붙거나, 화면 자판이 올라오거나, 보내지 못했다는 줄이 생겨 높이가 바뀌어도 맨 아래를 보고 있었으면 그대로 둔다
  const failed = outgoing.filter((it) => it.failed).length;
  useEffect(() => {
    const stay = () => { if (atEnd.current) toEnd(); };
    stay();
    const observer = new ResizeObserver(stay);
    observer.observe(box.current!);
    return () => observer.disconnect();
  }, [failed]);
  // 답장한 메시지로 옮겨 간다. 아직 받지 않은 옛것이면 거기까지 받은 뒤에 간다
  const [target, setTarget] = useState<{ id: string; seq: number } | null>(null), going = useRef<typeof target>(null);
  useEffect(() => {
    if (!target || going.current === target) return;
    const el = box.current!, line = el.querySelector<HTMLElement>(`[data-id="${target.id}"]`);
    if (!line) {
      if (hasOlder) void loadUntil(target.seq).then((loaded) => { if (!loaded) going.current = target; });
      return;
    }
    going.current = target;
    atEnd.current = false;
    el.scrollTop += line.getBoundingClientRect().top - el.getBoundingClientRect().top - (el.clientHeight - line.offsetHeight) / 2;
    line.focus({ preventScroll: true });
    line.animate([{ background: "var(--seed-color-bg-brand-weak)" }, { background: "var(--seed-color-bg-brand-weak)", offset: .6 }, { background: "transparent" }], FOUND_MS);
  });
  function scrolled() {
    const el = box.current!;
    atEnd.current = el.scrollHeight - el.scrollTop - el.clientHeight < NEAR_PX;
    setAway(!atEnd.current);
    if (atEnd.current) setUnseen(null);
    if (el.scrollTop < OLDER_PX && hasOlder) void loadOlder();
  }
  // 휴대폰 폭에서 한 장짜리 사진은 정사각형 자리에서 원본 비율로 바뀐다. 늘거나 준 만큼 옮겨 보던 자리를 지킨다
  function loaded({ target }: React.SyntheticEvent) {
    const el = box.current!;
    if (!(target instanceof HTMLImageElement) || !target.closest('[data-count="1"]')) return;
    if (atEnd.current) toEnd();
    else if (target.getBoundingClientRect().top < el.getBoundingClientRect().top) el.scrollTop += target.offsetHeight - target.offsetWidth;
    before.current.height = el.scrollHeight;
  }
  // 보던 자리보다 위의 메시지에 공감이 달리거나 없어지면 그만큼 옮긴다
  function grown(line: Element, by: number) {
    const el = box.current!;
    if (!atEnd.current && line.getBoundingClientRect().bottom < el.getBoundingClientRect().top + Math.max(by, 0)) el.scrollTop += by;
  }
  return (
    <div className={s.body}>
      {pin ? <Pinned key={pin.message.id} pin={pin} room={room} /> : null}
      <div ref={box} className={s.log} role="log" aria-label="대화" tabIndex={0} onScroll={scrolled} onLoadCapture={loaded}>
        {messages.map((it, i) => { const acts = actsOf(it, { mine: it.senderId === room.myParticipantId, closed: room.closed, pinned: it.id === pin?.message.id, sendable: !!onReply }); return <Line key={it.id} message={it} before={messages[i - 1]} after={messages[i + 1]} room={room} onPick={acts ? (spot, reactOnly) => setPicked({ message: it, spot, acts: reactOnly ? ONLY_REACT : acts }) : undefined} onReact={(type) => void chat.react(it, type)} onReactors={() => setAsked(it.id)} onGrow={grown} onReply={onReply} onGo={setTarget} profile={profile} badge={badges.get(it.senderId ?? "")} unread={unreadOf(it)} />; })}
        {outgoing.map((it) => <Sending key={it.clientMessageId} message={it} room={room} onGo={setTarget} onResend={() => chat.resend(it)} onDiscard={() => chat.discard(it)} />)}
      </div>
      {unseen ? <button type="button" className={s.unseen} onClick={toEnd}>{unseen.official ? <Logo size={24} /> : <ChatFace code={unseen.avatar} photo={unseen.photoUrl} size={24} />}<span className={s.hidden}>새 메시지 보기</span><strong>{unseen.sender && shortName(room.kind, unseen.sender)}</strong><span>{previewOf(unseen)}</span><Icon name="down" size={18} /></button>
        : away ? <button type="button" className={s.toEnd} aria-label="맨 아래로" onClick={toEnd}><Icon name="down" size={22} /></button> : null}
      {picked ? <MessageMenu {...picked} mine={picked.message.senderId === room.myParticipantId} onReact={(type) => void chat.react(picked.message, type)} onReactors={() => setAsked(picked.message.id)} onReply={() => onReply?.(picked.message)} onClose={() => setPicked(null)} /> : null}
      {reactors ? <ReactorSheet message={reactors} room={room} onClose={() => setAsked(null)} /> : null}
    </div>
  );
}

/** 누른 단추의 바로 아래 */
const under = (e: React.MouseEvent): Spot => { const { left, bottom } = e.currentTarget.getBoundingClientRect(); return { x: left, y: bottom + 4 }; };
const minute = (message: ChatMessage) => seoulTime(message.createdAt);
/** 메시지 안의 주소를 누를 수 있게 한다. 우리 화면은 여기서, 바깥은 새 창으로 연다 */
const withLinks = (text: string) => splitUrls(text).map((part, i) => {
  if (i % 2 === 0) return part;
  const { origin, pathname, search, hash } = new URL(part);
  return origin === location.origin ? <Link key={i} href={pathname + search + hash}>{part}</Link> : <a key={i} href={part} target="_blank" rel="noopener noreferrer">{part}</a>;
});
/** 한 사람이 같은 분에 이어서 한 말인지. 분이 바뀌면 얼굴과 이름이 다시 나온다 */
const joined = (a: ChatMessage | undefined, b: ChatMessage | undefined) => !!a && !!b && a.type === "MESSAGE" && b.type === "MESSAGE" && a.senderId === b.senderId && a.sender === b.sender && minute(a) === minute(b);

function Line({ message, before, after, room, badge, unread, profile, onPick, onReact, onReactors, onGrow, onReply, onGo }: { profile: string | null; onReply?: (message: ChatMessage) => void; onGo: (to: { id: string; seq: number }) => void; message: ChatMessage; before?: ChatMessage; after?: ChatMessage; room: Room; badge?: string | null; unread: number; /** 이 메시지로 할 일이 없으면 없다. reactOnly면 공감 줄만 연다 */ onPick?: (spot: Spot, reactOnly?: boolean) => void; onReact: (type: ChatReactionType | null) => void; onReactors: () => void; onGrow: (line: Element, by: number) => void }) {
  const { type, avatar, photoUrl, createdAt, reply, story, emoticon, game, quiz } = message, me = message.senderId === room.myParticipantId, sender = message.sender && shortName(room.kind, message.sender);
  // 손가락으로는 길게 누르고, 마우스는 오른쪽을 누르거나 옆의 버튼을, 키보드로는 옆의 버튼을 누른다. 달린 공감을 그렇게 누르면 누가 했는지 보인다
  const pressing = useRef<ReturnType<typeof setTimeout>>(undefined), pressed = useRef(false), selected = useRef(false);
  const opens = (target: EventTarget) => ((target as Element).closest("[data-reactions]") ? onReactors : onPick);
  const stop = () => clearTimeout(pressing.current);
  const press = (e: React.PointerEvent) => { pressed.current = false; const selection = getSelection(); selected.current = !!selection?.toString() && selection.containsNode(e.target as Node, true); const open = opens(e.target); if (open && e.pointerType === "touch") { const spot = { x: e.clientX, y: e.clientY }; pressing.current = setTimeout(() => { pressed.current = true; open(spot); }, LONG_PRESS_MS); } };
  // 골라 둔 글을 누르면 브라우저의 메뉴를 그대로 쓴다. 오른쪽을 누르면 낱말을 저절로 고르는 브라우저가 있어 누르기 전의 것을 본다
  const context = (e: React.MouseEvent) => { const open = opens(e.target); if (!open || (!pressed.current && selected.current)) return; e.preventDefault(); stop(); if (!pressed.current) open({ x: e.clientX, y: e.clientY }); pressed.current = true; };
  // 손을 뗄 때의 누름이 방금 뜬 창의 바깥을 눌러 닫지 않게 한다
  const release = (e: React.TouchEvent) => { if (pressed.current) e.preventDefault(); };
  useEffect(() => () => clearTimeout(pressing.current), []);
  const day = !before || minute(before).slice(0, 10) !== minute(message).slice(0, 10) ? <p className={s.day}><Icon name="calendar" size={13} />{chatDay(createdAt)}</p> : null;
  if (type !== "MESSAGE") return <>{day}<p className={s.note}>{noteOf(room.kind, message)}</p></>;
  const starts = !joined(before, message), timed = !joined(message, after);
  const face = message.official ? <Logo /> : <ChatFace code={avatar} photo={photoUrl} size={36} />, quote = reply ? <Quote reply={reply} room={room} onGo={onGo} /> : null;
  // 미니게임과 퀴즈는 카드로 보인다. text에는 같은 내용이 글로 있다
  const text = game || quiz || message.shared ? "" : message.text;
  const files = message.shared ? <SharedCard shared={message.shared} /> : game ? <GameCard game={game} /> : quiz ? <QuizCard quiz={quiz} /> : emoticon ? <Sent emoticon={emoticon} /> : <><Photos message={message} /><Documents message={message} /></>;
  return (
    <>
      {day}
      <div className={s.line} data-id={message.id} tabIndex={-1} data-mine={me ? "" : undefined} data-starts={starts ? "" : undefined}>
        {me ? null : <span className={s.who}>{!starts ? null : profile ? <Link href={profile} className={s.face} aria-label={`${sender} 님 프로필 보기`}>{face}</Link> : face}</span>}
        <div onContextMenu={context} onPointerDown={press} onPointerUp={stop} onPointerCancel={stop} onPointerMove={stop} onTouchEnd={release}>
          {me ? <span className={s.hidden}>내가 보낸 메시지</span> : starts ? <p className={s.name}>{sender}{badge ? <b>{badge}</b> : null}</p> : <span className={s.hidden}>{sender}</span>}
          {story ? <StoryReply story={story} /> : null}
          {text ? files : quote ? <div className={s.words}><div className={s.bubble}>{quote}</div></div> : null}
          <div className={s.words} data-said="">{text ? <div className={s.bubble} data-tail={starts && !message.files.length && !message.documents.length ? "" : undefined}>{quote}<p>{withLinks(text)}</p></div> : <div>{files}</div>}<span className={s.beside}>{unread || timed ? <span className={s.meta}>{unread ? <b>{unread}<span className={s.hidden}>명이 아직 안 읽었어요</span></b> : null}{timed ? <time dateTime={createdAt}>{chatTime(createdAt)}</time> : null}</span> : null}{onPick ? <span className={s.picks}>{onReply ? <><button type="button" className={s.pick} aria-label="답장하기" onClick={() => onReply(message)}><Icon name="reply" size={16} /></button><button type="button" className={s.pick} aria-label="공감하기" aria-haspopup="menu" onClick={(e) => onPick(under(e), true)}><Icon name="smilePlus" size={16} /></button></> : null}<button type="button" className={s.pick} aria-label="메시지 더 보기" aria-haspopup="menu" onClick={(e) => onPick(under(e))}><Icon name="more" size={16} /></button></span> : null}</span></div>
          <Reactions message={message} canReact={!!onReply} onReact={onReact} onGrow={onGrow} />
        </div>
      </div>
    </>
  );
}

function Sending({ message: { content, photos, documents, reply, emoticon, failed }, room, onGo, onResend, onDiscard }: { message: Outgoing; room: Room; onGo: (to: { id: string; seq: number }) => void; onResend: () => void; onDiscard: () => void }) {
  const quote = reply ? <Quote reply={reply} room={room} onGo={onGo} /> : null;
  return (
    <div className={s.line} data-mine="" data-starts="" data-failed={failed ? "" : undefined} data-sending={failed ? undefined : ""}>
      <div>
        {quote && !content ? <div className={s.words}><div className={s.bubble}>{quote}</div></div> : null}
        {emoticon ? <Picture emoticon={emoticon} /> : null}
        {photos.length ? <div className={s.photos} data-count={photos.length}>{photos.map((it) => <span key={it.url}><img src={it.url} alt="" /></span>)}</div> : null}
        {documents.length ? <ul className={s.documents}>{documents.map((it) => <li key={it.name}><span><Icon name="paper" /><span><strong>{it.name}</strong><small>{sizeLabel(it.size)}</small></span></span></li>)}</ul> : null}
        {content ? <div className={s.words}><div className={s.bubble} data-tail="">{quote}<p>{withLinks(content)}</p></div></div> : null}
        {failed ? <p className={s.failed} role="alert"><Icon name="alert" size={16} />보내지 못했어요<button type="button" onClick={onResend}>다시 보내기</button><button type="button" onClick={onDiscard}>지우기</button></p> : <span className={s.hidden}>보내고 있어요</span>}
      </div>
    </div>
  );
}

function Write({ room, reply, onCancel, onSend }: { room: Room; /** 답장할 메시지 */ reply: ChatReply | null; onCancel: () => void; onSend: (content: string, files: File[], documents: File[], emoticon?: Emoticon) => void }) {
  const [text, setText] = useKept("text", ""), photos = useRef<HTMLInputElement>(null), documents = useRef<HTMLInputElement>(null), [asking, setAsking] = useState(false), input = useRef<HTMLTextAreaElement>(null);
  const me = useMe(), [choosing, setChoosing] = useState(false), [emoticon, setEmoticon] = useState<Emoticon | null>(null);
  const replyId = reply?.id;
  useEffect(() => { if (replyId) input.current?.focus(); }, [replyId]);
  // 대화를 누르면 이모티콘을 닫는다. 대화는 옆의 Log가 그려 문서에서 누름을 받는다
  const opened = choosing || !!emoticon;
  useEffect(() => {
    if (!opened) return;
    const close = (e: MouseEvent) => { if (!(e.target as Element).closest('[role="log"]')) return; setChoosing(false); setEmoticon(null); };
    document.addEventListener("click", close);
    return () => document.removeEventListener("click", close);
  }, [opened]);
  function sendEmoticon(picked: Emoticon) {
    onSend("", [], [], picked);
    addRecent(me.id, picked.id);
    setEmoticon(null);
  }
  // 이모티콘은 글과 따로 보내므로, 적던 글은 그대로 둔다
  function submit() {
    if (emoticon) return sendEmoticon(emoticon);
    if (!text.trim()) return;
    onSend(text.trim(), [], []);
    setText("");
    input.current?.focus();
  }
  function pick(e: React.ChangeEvent<HTMLInputElement>) {
    const files = [...(e.target.files ?? [])];
    e.target.value = ""; // 같은 사진을 다시 골라도 알 수 있게 비운다
    if (files.length > MAX_PHOTOS) toastError(`사진은 ${MAX_PHOTOS}장까지 보낼 수 있어요.`);
    else if (files.length) onSend("", files, []);
  }
  function pickDocuments(e: React.ChangeEvent<HTMLInputElement>) {
    const files = [...(e.target.files ?? [])];
    e.target.value = "";
    if (files.length > MAX_DOCUMENTS) toastError(`파일은 ${MAX_DOCUMENTS}개까지 보낼 수 있어요.`);
    else if (files.some((it) => it.size > MAX_BYTES)) toastError("파일 하나에 10MB까지 보낼 수 있어요.");
    else if (files.length) onSend("", [], files);
  }
  const ask = (input: React.RefObject<HTMLInputElement | null>) => { input.current?.click(); setAsking(false); };
  // 한글을 조합하는 중의 엔터와, 화면 자판의 엔터는 보내지 않는다
  function key(e: React.KeyboardEvent) {
    if (e.key === "Escape" && emoticon) return setEmoticon(null);
    if (e.key === "Escape" && reply && !e.nativeEvent.isComposing) return onCancel();
    if (e.key !== "Enter" || e.shiftKey || e.nativeEvent.isComposing || matchMedia("(pointer: coarse)").matches) return;
    e.preventDefault();
    submit();
  }
  return (
    <>
    <div className={s.compose}>
    {reply ? <div className={s.replying}><Quote reply={reply} room={room} /><button type="button" aria-label="답장 그만두기" onClick={() => { onCancel(); input.current?.focus(); }}><Icon name="no" size={20} /></button></div> : null}
    {emoticon ? <Preview emoticon={emoticon} onSend={() => sendEmoticon(emoticon)} onClose={() => setEmoticon(null)} /> : null}
    <form className={s.write} onSubmit={(e) => { e.preventDefault(); submit(); }}>
      <textarea ref={input} rows={1} maxLength={MAX_LENGTH} aria-label="메시지" placeholder={reply ? "답장 메시지 입력" : "메시지 입력"} value={text} onChange={(e) => setText(e.target.value)} onKeyDown={key} onFocus={() => { if (matchMedia("(pointer: coarse)").matches) setChoosing(false); }} />
      <button type="button" className={s.tool} aria-label="사진이나 파일 보내기" onClick={() => setAsking(true)}><Icon name="plus" size={22} /></button>
      <button type="button" className={s.tool} aria-label={choosing ? "이모티콘 닫기" : "이모티콘 고르기"} aria-expanded={choosing} onClick={() => { setChoosing(!choosing); setEmoticon(null); }}><Icon name="smile" size={22} /></button>
      <button type="button" className={`${s.tool} ${s.file}`} aria-label="파일 보내기" onClick={() => documents.current?.click()}><Icon name="paper" size={22} /></button>
      <button type="submit" className={s.send} disabled={!emoticon && !text.trim()}><span>전송</span><Icon name="arrow" size={20} /></button>
      <input ref={photos} type="file" accept="image/jpeg,image/png,image/webp" multiple hidden aria-label="보낼 사진 고르기" onChange={pick} />
      <input ref={documents} type="file" accept={ACCEPT_DOCUMENTS} multiple hidden aria-label="보낼 파일 고르기" onChange={pickDocuments} />
      {asking ? (
        <Sheet title="무엇을 보낼까요?" onClose={() => setAsking(false)}>
          <button type="button" onClick={() => ask(photos)}><span className={s.act}><Icon name="photo" />사진</span></button>
          <button type="button" onClick={() => ask(documents)}><span className={s.act}><Icon name="clip" /><span>파일<small>PDF, 문서, 발표 자료, 표, 한글 파일</small></span></span></button>
          <Link href={`${GAMES}/new?chat=${room.id}`}><span className={s.act}><Icon name="wheel" /><span>미니게임<small>이 채팅방 사람들과 같이 해요</small></span></span></Link>
        </Sheet>
      ) : null}
    </form>
    </div>
    {choosing ? <Picker picked={emoticon} onPick={(it) => (it.id === emoticon?.id ? sendEmoticon(it) : setEmoticon(it))} /> : null}
    </>
  );
}
