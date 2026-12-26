"use client";

import Link from "next/link";
import { usePathname } from "next/navigation";
import { useState, type ReactNode } from "react";
import c from "@/components/community/community.module.css";
import { Face } from "@/components/Face";
import { Icon } from "@/components/Icon";
import { Skeleton, THREE } from "@/components/Skeleton";
import { SectionFailed } from "@/components/state/AppStates";
import ui from "@/components/ui.module.css";
import type { ChatDomain, ChatRoom, ChatRoomKind } from "@/lib/api";
import { isNamed, noteOf, previewOf, refreshRooms, roomHref, roomTime, shortName, useChatRooms } from "@/lib/chat";
import { GATHER } from "@/lib/gather";
import s from "./chat.module.css";
import { CourseRooms } from "./CourseRooms";

const TABS: { value: ChatDomain | null; label: string }[] = [{ value: null, label: "모두" }, { value: "COURSE", label: "과목" }, { value: "TEAM", label: "팀" }, { value: "GATHER", label: "같이 하기" }, { value: "FRIEND", label: "친구" }, { value: "MARKET", label: "장터" }, { value: "CLUB", label: "동아리" }];
const KINDS: Record<ChatRoomKind, string> = { MARKET_DIRECT: "장터", MARKET_GROUP: "장터", CLUB_GROUP: "동아리", CLUB_LEADER_GROUP: "동아리 회장단", FRIEND_DIRECT: "친구", COURSE_GROUP: "과목 채팅", TEAM_GROUP: "팀 채팅", GATHER_GROUP: "같이 하기" };

const EMPTY: Record<"GATHER" | "FRIEND" | "MARKET" | "CLUB", ReactNode> = {
  GATHER: <><h2>함께하는 학생과 나눈 이야기가 여기에 모여요</h2><p>밥, 택시, 팀플을 같이할 사람을 찾아보세요.</p><Link href={GATHER} className={ui.btn}>같이 하기 보기</Link></>,
  FRIEND: <><h2>친구와 나눈 이야기가 여기에 모여요</h2><p>연락처를 몰라도 대화할 수 있어요.</p><Link href="/friends" className={ui.btn}>친구 보기</Link></>,
  MARKET: <><h2>거래하면서 나눈 이야기가 여기에 모여요</h2><p>마음에 드는 물건을 찾아 말을 걸어 보세요.</p><Link href="/market" className={ui.btn}>장터 보기</Link></>,
  CLUB: <><h2>동아리 사람들과 나눈 이야기가 여기에 모여요</h2><p>내 동아리에서 채팅방에 들어가 보세요.</p><Link href="/clubs/mine" className={ui.btn}>내 동아리 보기</Link></>,
};

/** all은 모든 서비스가 섞인 목록이라 어느 채팅인지 함께 적는다 */
function Row({ room, all, open }: { room: ChatRoom; all: boolean; open: boolean }) {
  const { lastMessage: last, unreadCount, kind } = room, direct = room.peer !== null, about = kind === "FRIEND_DIRECT" ? [] : kind === "CLUB_LEADER_GROUP" ? [all ? "" : KINDS[kind]] : [room.label, direct && room.title];
  const said = last?.type === "MESSAGE" && last.sender && !direct && last.senderId !== room.myParticipantId && isNamed(kind) ? `${shortName(kind, last.sender)}: ` : "";
  const unread = open ? 0 : unreadCount;
  return (
    <li>
      <Link href={roomHref(room)} className={s.row} aria-current={open ? "page" : undefined}>
        {room.avatars.length > 1 ? <span className={s.pair}>{room.avatars.map((it, i) => <Face key={i} code={it} size={32} />)}</span> : <Face code={room.peerAvatar ?? room.avatars[0] ?? null} size={48} icon={direct ? "person" : "people"} />}
        <span className={s.text}>
          <strong><span>{room.peer === null ? room.title : shortName(kind, room.peer)}</span>{kind === "CLUB_LEADER_GROUP" ? <b>{room.label}</b> : null}{!direct ? <small aria-label={`${room.memberCount}명`}>{room.memberCount}</small> : null}{room.muted ? <><Icon name="mute" size={16} /><span className={s.hidden}>알림 꺼짐</span></> : null}</strong>
          <span>{!last ? null : last.type === "MESSAGE" ? said + previewOf(last) : noteOf(kind, last)}</span>
          <small>{[...(all ? [KINDS[kind]] : []), ...about].filter(Boolean).join(" · ") || "단체 채팅"}</small>
        </span>
        <span className={s.side}>{last ? <time dateTime={last.createdAt}>{roomTime(last.createdAt)}</time> : null}{unread ? <b aria-label={`읽지 않은 메시지 ${unread}개`}>{unread > 99 ? "99+" : unread}</b> : null}</span>
      </Link>
    </li>
  );
}

/** 채팅의 틀. 넓은 화면은 왼쪽 목록과 오른쪽 대화이고, 휴대폰은 목록이나 대화 하나만 보인다. home은 이 서비스의 채팅 목록 주소이고 방은 그 아래에 있다 */
export function ChatFrame({ home, empty, tools, children }: { home: string; /** 목록이 비었을 때의 안내와 버튼 */ empty: ReactNode; /** 모든 서비스가 모인 목록에만 있다. 제목 옆의 버튼이고, 있으면 갈래를 고를 수 있다 */ tools?: ReactNode; children: ReactNode }) {
  const path = usePathname(), { rooms, error } = useChatRooms(), [only, setOnly] = useState<ChatDomain | null>(null);
  const all = !!tools, shown = only ? rooms?.filter((it) => it.kind.startsWith(`${only}_`)) : rooms;
  return (
    <div className={s.frame} data-room={path === home ? undefined : ""}>
      <aside className={s.list}>
        {all ? <div className={s.head}><h1>채팅</h1>{tools}</div> : <h1>채팅</h1>}
        {all ? <div className={s.kinds} role="group" aria-label="채팅 갈래">{TABS.map((it) => <button key={it.label} type="button" aria-pressed={only === it.value} onClick={() => setOnly(it.value)}>{it.label}</button>)}</div> : null}
        {!shown && error ? <SectionFailed className={s.empty} message={`채팅을 불러오지 못했어요. ${error}`} onRetry={() => void refreshRooms()} />
          : !shown ? <ul inert>{THREE.map((i) => <li key={i}><div className={s.row}><Skeleton w="48px" h="48px" radius="16" /><span className={s.text}><strong><Skeleton w="50%" /></strong><span><Skeleton w="80%" /></span></span></div></li>)}</ul>
          : shown.length ? <ul>{shown.map((it) => <Row key={it.id} room={it} all={all} open={path === `${home}/${it.id}`} />)}</ul>
          : only === "COURSE" ? null
          : <div className={s.empty}><Icon name="talk" size={40} />{only && only !== "TEAM" ? EMPTY[only] : empty}</div>}
        {only === "COURSE" ? <CourseRooms key={shown?.length} joined={shown?.length ?? 0} /> : null}
      </aside>
      {children}
    </div>
  );
}

/** 넓은 화면에서 아직 방을 고르지 않았을 때의 오른쪽 */
export const ChatNothing = () => <section className={`${s.room} ${s.nothing}`}><p className={c.none}>왼쪽에서 채팅을 골라 보세요.</p></section>;
