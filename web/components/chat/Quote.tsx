"use client";

/* eslint-disable @next/next/no-img-element -- 로그인 쿠키로 받는 사진이라 next/image를 쓸 수 없다 */
import Link from "next/link";
import { useState } from "react";
import { photoUrl, type ChatReply, type ChatRoom, type ChatStory } from "@/lib/api";
import { onlyName, shortName } from "@/lib/chat";
import s from "./chat.module.css";

/** 답장 위에 붙는 원래 메시지. onGo가 있으면 눌러서 그 자리로 간다 */
export function Quote({ reply, room, onGo }: { reply: ChatReply; room: ChatRoom; onGo?: (to: { id: string; seq: number }) => void }) {
  if (!reply.id) return <div className={s.quoted}><strong>답장</strong><span>볼 수 없는 메시지예요</span></div>;
  // 1:1 방에서는 머리줄처럼 이름만 적는다
  const name = reply.senderId === room.myParticipantId ? "나" : reply.sender === room.peer ? onlyName(reply.sender) : shortName(room.kind, reply.sender);
  const { id, seq } = reply, said = <><strong>{name}에게 답장</strong><span>{reply.content}</span></>;
  return onGo ? <button type="button" className={s.quoted} onClick={() => onGo({ id, seq })}>{said}<span className={s.hidden}>원래 메시지로 가기</span></button> : <div className={s.quoted}>{said}</div>;
}

/** 스토리에 한 답장 위에 붙는 작은 사진. 누르면 그 스토리가 열린다 */
export function StoryReply({ story }: { story: ChatStory }) {
  const [gone, setGone] = useState(false);
  return (
    <div className={s.story}>
      <p>스토리에 답장했어요</p>
      {story.id && !gone ? <Link href={`/community/stories/${story.memberId}?story=${story.id}`} scroll={false} aria-label="스토리 보기"><img src={photoUrl({ path: story.photoPath })} alt="" onError={() => setGone(true)} /></Link> : <span>사라진 스토리예요</span>}
    </div>
  );
}
