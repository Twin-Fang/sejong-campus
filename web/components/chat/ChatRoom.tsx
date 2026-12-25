"use client";

/* eslint-disable @next/next/no-img-element -- 로그인한 참여자만 받는 사진이라 Next 이미지 서버를 거치지 않는다 */
import Link from "next/link";
import { useEffect, useLayoutEffect, useRef, useState, type ReactNode } from "react";
import { Face } from "@/components/Face";
import { Icon } from "@/components/Icon";
import { Skeleton, THREE, Waiting } from "@/components/Skeleton";
import { LoadFailed, Missing } from "@/components/state/AppStates";
import { ApiError, chatPhotoUrl, type ChatMessage } from "@/lib/api";
import { reasonOf } from "@/lib/community";
import { useKept } from "@/lib/kept";
import { toastError } from "@/lib/toast";
import type { ChatRoomState, Outgoing } from "@/lib/useChatRoom";
import { clock, fullDay, seoulTime } from "@/lib/when";
import { RoomMenu } from "./RoomMenu";
import s from "./chat.module.css";

const MAX_PHOTOS = 5, MAX_LENGTH = 1000, NEAR_PX = 80, OLDER_PX = 200;

/** 채팅방. top은 방 위에 붙는 이 서비스의 글 요약이고, leaveDesc는 나가면 어떻게 되는지 알리는 말이다. chat은 useChatRoom이 준다 */
export function ChatRoom({ chat, home, top, leaveDesc }: { chat: ChatRoomState; home: string; top?: ReactNode; leaveDesc: string }) {
  const { detail, error } = chat;
  if (error instanceof ApiError && (error.status === 404 || error.status === 400)) return <section className={s.room}><Missing title="채팅방을 찾지 못했어요" /></section>;
  if (error && !detail) return <section className={s.room}><LoadFailed title="채팅을 불러오지 못했어요" desc={reasonOf(error)} /></section>;
  if (!detail) return <section className={s.room} aria-busy="true"><Waiting><div className={s.top}><h2><Skeleton w="9em" /></h2></div><div className={s.log}>{THREE.map((i) => <p key={i} className={s.line}><Skeleton w="50%" h="42px" radius="16" /></p>)}</div></Waiting></section>;
  const { room, participants } = detail, { peer } = room;
  const other = peer === null ? undefined : participants.find((it) => it.id !== room.myParticipantId);
  const closed = peer === null ? "" : !other ? "상대가 채팅방에서 나갔어요. 지난 대화는 볼 수 있어요." : other.blocked ? "내가 차단한 학생이에요. 내 정보에서 차단을 풀면 다시 대화할 수 있어요." : "";
  const name = peer?.slice(peer.lastIndexOf(" ") + 1), about = peer?.slice(0, -(name?.length ?? 0)).trim();
  return (
    <section className={s.room} aria-label={peer ?? room.title}>
      <div className={s.top}>
        <Link href={home} className={s.back} aria-label="채팅 목록으로"><Icon name="left" /></Link>
        {peer === null ? <h2>{room.title}<small>{!top && room.label ? `${room.label} · ` : ""}{room.memberCount}명이 함께 있어요</small></h2>
          : <h2><span className={s.wide}>{peer}</span><span className={s.narrow}>{about ? `${name} 님` : peer}{about ? <small>{about}</small> : null}</span></h2>}
        <RoomMenu chat={chat} detail={detail} home={home} leaveDesc={leaveDesc} />
      </div>
      {top}
      <Log chat={chat} mine={room.myParticipantId} group={peer === null} badges={new Map(participants.map((it) => [it.id, it.badge]))} />
      {closed ? <p className={s.closed}>{closed}</p> : <Write onSend={chat.send} />}
    </section>
  );
}

function Log({ chat, mine, group, badges }: { chat: ChatRoomState; mine: string; group: boolean; /** 참여자마다의 글쓴이, 운영진 표시 */ badges: Map<string, string | null> }) {
  const { messages, outgoing, hasOlder, loadOlder } = chat;
  const box = useRef<HTMLDivElement>(null), atEnd = useRef(true), before = useRef<{ first?: string; last?: string; sent: number; height: number }>({ sent: 0, height: 0 });
  const [unseen, setUnseen] = useState(false);
  const first = messages[0]?.id, last = messages.at(-1)?.id, sent = outgoing.length;
  const toEnd = () => { const el = box.current; if (el) el.scrollTop = el.scrollHeight; };
  // 위에 이전 메시지가 붙으면 늘어난 만큼 내려 보던 자리를 지킨다. 맨 아래를 보고 있거나 내가 보냈으면 맨 아래로 간다
  useLayoutEffect(() => {
    const el = box.current, was = before.current;
    if (!el) return;
    if (atEnd.current || sent > was.sent) toEnd();
    else {
      if (first !== was.first) el.scrollTop += el.scrollHeight - was.height;
      if (last !== was.last) setUnseen(true);
    }
    before.current = { first, last, sent, height: el.scrollHeight };
  }, [first, last, sent, messages.length]);
  // 글 요약이 늦게 붙거나, 화면 자판이 올라오거나, 보내지 못했다는 줄이 생겨 높이가 바뀌어도 맨 아래를 보고 있었으면 그대로 둔다
  const failed = outgoing.filter((it) => it.failed).length;
  useEffect(() => {
    const stay = () => { if (atEnd.current) toEnd(); };
    stay();
    const observer = new ResizeObserver(stay);
    observer.observe(box.current!);
    return () => observer.disconnect();
  }, [failed]);
  function scrolled() {
    const el = box.current!;
    atEnd.current = el.scrollHeight - el.scrollTop - el.clientHeight < NEAR_PX;
    if (atEnd.current) setUnseen(false);
    if (el.scrollTop < OLDER_PX && hasOlder) void loadOlder();
  }
  return (
    <div className={s.body}>
      <div ref={box} className={s.log} role="log" aria-label="대화" tabIndex={0} onScroll={scrolled}>
        {messages.map((it, i) => <Line key={it.id} message={it} before={messages[i - 1]} after={messages[i + 1]} mine={mine} group={group} badge={badges.get(it.senderId ?? "")} />)}
        {outgoing.map((it) => <Sending key={it.clientMessageId} message={it} onResend={() => chat.resend(it)} onDiscard={() => chat.discard(it)} />)}
      </div>
      {unseen ? <button type="button" className={s.unseen} onClick={toEnd}>새 메시지 보기<Icon name="down" size={18} /></button> : null}
    </div>
  );
}

const minute = (message: ChatMessage) => seoulTime(message.createdAt);
/** 한 사람이 이어서 한 말인지 */
const joined = (a: ChatMessage | undefined, b: ChatMessage | undefined) => !!a && !!b && a.type === "MESSAGE" && b.type === "MESSAGE" && a.senderId === b.senderId && a.sender === b.sender && minute(a).slice(0, 10) === minute(b).slice(0, 10);

function Line({ message, before, after, mine, group, badge }: { message: ChatMessage; before?: ChatMessage; after?: ChatMessage; mine: string; group: boolean; badge?: string | null }) {
  const { type, content, files, sender, avatar, createdAt } = message, me = message.senderId === mine;
  const day = !before || minute(before).slice(0, 10) !== minute(message).slice(0, 10) ? <p className={s.day}>{fullDay(createdAt)}</p> : null;
  if (type !== "MESSAGE") return <>{day}<p className={s.note}>{content}</p></>;
  const starts = !joined(before, message), timed = !joined(message, after) || minute(message) !== minute(after!);
  return (
    <>
      {day}
      <div className={s.line} data-mine={me ? "" : undefined} data-starts={starts ? "" : undefined}>
        {group && !me ? <span className={s.who}>{starts ? <Face code={avatar} size={36} /> : null}</span> : null}
        <div>
          {me ? <span className={s.hidden}>내가 보낸 메시지</span> : group && starts ? <p className={s.name}>{sender}{badge ? <b>{badge}</b> : null}</p> : <span className={s.hidden}>{sender}</span>}
          {files.length ? <div className={s.photos}>{files.map((it, i) => <a key={it.id} href={chatPhotoUrl(message, it.id)} target="_blank" rel="noopener noreferrer"><img src={chatPhotoUrl(message, it.id)} alt={`보낸 사진 ${i + 1}`} /></a>)}</div> : null}
          <div className={s.words}>{content ? <p>{content}</p> : null}{timed ? <time dateTime={createdAt}>{clock(createdAt)}</time> : null}</div>
        </div>
      </div>
    </>
  );
}

function Sending({ message: { content, photos, failed }, onResend, onDiscard }: { message: Outgoing; onResend: () => void; onDiscard: () => void }) {
  return (
    <div className={s.line} data-mine="" data-starts="" data-failed={failed ? "" : undefined} data-sending={failed ? undefined : ""}>
      <div>
        {photos.length ? <div className={s.photos}>{photos.map((it) => <span key={it.url}><img src={it.url} alt="" /></span>)}</div> : null}
        {content ? <div className={s.words}><p>{content}</p></div> : null}
        {failed ? <p className={s.failed} role="alert"><Icon name="alert" size={16} />보내지 못했어요<button type="button" onClick={onResend}>다시 보내기</button><button type="button" onClick={onDiscard}>지우기</button></p> : <span className={s.hidden}>보내고 있어요</span>}
      </div>
    </div>
  );
}

function Write({ onSend }: { onSend: (content: string, files?: File[]) => void }) {
  const [text, setText] = useKept("text", ""), picker = useRef<HTMLInputElement>(null), input = useRef<HTMLTextAreaElement>(null);
  function submit() {
    if (!text.trim()) return;
    onSend(text.trim());
    setText("");
    input.current?.focus();
  }
  function pick(e: React.ChangeEvent<HTMLInputElement>) {
    const files = [...(e.target.files ?? [])];
    e.target.value = ""; // 같은 사진을 다시 골라도 알 수 있게 비운다
    if (files.length > MAX_PHOTOS) toastError(`사진은 ${MAX_PHOTOS}장까지 보낼 수 있어요.`);
    else if (files.length) onSend("", files);
  }
  // 한글을 조합하는 중의 엔터와, 화면 자판의 엔터는 보내지 않는다
  function key(e: React.KeyboardEvent) {
    if (e.key !== "Enter" || e.shiftKey || e.nativeEvent.isComposing || matchMedia("(pointer: coarse)").matches) return;
    e.preventDefault();
    submit();
  }
  return (
    <form className={s.write} onSubmit={(e) => { e.preventDefault(); submit(); }}>
      <button type="button" className={s.photo} aria-label="사진 보내기" onClick={() => picker.current?.click()}><Icon name="photo" size={26} /></button>
      <input ref={picker} type="file" accept="image/jpeg,image/png,image/webp" multiple hidden aria-label="보낼 사진 고르기" onChange={pick} />
      <textarea ref={input} rows={1} maxLength={MAX_LENGTH} aria-label="메시지" placeholder="메시지를 적어 보세요" value={text} onChange={(e) => setText(e.target.value)} onKeyDown={key} />
      <button type="submit" className={s.send} aria-label="보내기" disabled={!text.trim()}><Icon name="arrow" /></button>
    </form>
  );
}
