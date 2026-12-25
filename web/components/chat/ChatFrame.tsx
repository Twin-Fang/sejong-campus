"use client";

import Link from "next/link";
import { usePathname } from "next/navigation";
import type { ReactNode } from "react";
import c from "@/components/community/community.module.css";
import { Face } from "@/components/Face";
import { Icon } from "@/components/Icon";
import { Skeleton, THREE } from "@/components/Skeleton";
import { SectionFailed } from "@/components/state/AppStates";
import type { ChatRoom } from "@/lib/api";
import { previewOf, refreshRooms, roomTime, useChatRooms } from "@/lib/chat";
import s from "./chat.module.css";

function Row({ room, href, open }: { room: ChatRoom; href: string; open: boolean }) {
  const { lastMessage: last, unreadCount } = room, unread = open ? 0 : unreadCount;
  return (
    <li>
      <Link href={href} className={s.row} aria-current={open ? "page" : undefined}>
        {room.avatars.length > 1 ? <span className={s.pair}>{room.avatars.map((it, i) => <Face key={i} code={it} size={32} />)}</span> : <Face code={room.peerAvatar ?? room.avatars[0] ?? null} size={48} icon={room.peer === null ? "people" : "person"} />}
        <span className={s.text}>
          <strong><span>{room.peer ?? room.title}</span>{room.peer === null ? <small aria-label={`${room.memberCount}명`}>{room.memberCount}</small> : null}{room.muted ? <><Icon name="mute" size={16} /><span className={s.hidden}>알림 꺼짐</span></> : null}</strong>
          <span>{last ? previewOf(last) : null}</span>
          <small>{room.peer === null ? room.label ?? "단체 채팅" : [room.label, room.title].filter(Boolean).join(" · ")}</small>
        </span>
        <span className={s.side}>{last ? <time dateTime={last.createdAt}>{roomTime(last.createdAt)}</time> : null}{unread ? <b aria-label={`읽지 않은 메시지 ${unread}개`}>{unread > 99 ? "99+" : unread}</b> : null}</span>
      </Link>
    </li>
  );
}

/** 채팅의 틀. 넓은 화면은 왼쪽 목록과 오른쪽 대화이고, 휴대폰은 목록이나 대화 하나만 보인다. home은 이 서비스의 채팅 목록 주소이고 방은 그 아래에 있다 */
export function ChatFrame({ home, empty, children }: { home: string; /** 목록이 비었을 때의 안내와 버튼 */ empty: ReactNode; children: ReactNode }) {
  const path = usePathname(), { rooms, error } = useChatRooms();
  return (
    <div className={s.frame} data-room={path === home ? undefined : ""}>
      <aside className={s.list}>
        <h1>채팅</h1>
        {!rooms && error ? <SectionFailed className={s.empty} message={`채팅을 불러오지 못했어요. ${error}`} onRetry={() => void refreshRooms()} />
          : !rooms ? <ul inert>{THREE.map((i) => <li key={i}><div className={s.row}><Skeleton w="48px" h="48px" radius="16" /><span className={s.text}><strong><Skeleton w="50%" /></strong><span><Skeleton w="80%" /></span></span></div></li>)}</ul>
          : rooms.length ? <ul>{rooms.map((it) => <Row key={it.id} room={it} href={`${home}/${it.id}`} open={path === `${home}/${it.id}`} />)}</ul>
          : <div className={s.empty}><Icon name="chat" size={40} />{empty}</div>}
      </aside>
      {children}
    </div>
  );
}

/** 넓은 화면에서 아직 방을 고르지 않았을 때의 오른쪽 */
export const ChatNothing = () => <section className={`${s.room} ${s.nothing}`}><p className={c.none}>왼쪽에서 채팅을 골라 보세요.</p></section>;
