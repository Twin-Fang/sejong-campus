"use client";

import { Button } from "@mantine/core";
import { useParams } from "next/navigation";
import { useCallback, useState, type ReactNode } from "react";
import { Avatar } from "@/components/Avatar";
import { Chip } from "@/components/Chip";
import { adminPhotoUrl, supportApi, type SupportRoom } from "@/lib/api";
import { roomTime } from "@/lib/chat";
import { AdminLink as Link } from "../AdminLink";
import { useRefresh } from "../chats/Conversation";
import { useLoad } from "../useLoad";
import { RefreshList } from "./refreshList";
import s from "./support.module.css";

function Row({ room, open }: { room: SupportRoom; open: boolean }) {
  return (
    <li>
      <Link href={`/admin/support/${room.memberId}`} className={s.row} aria-current={open ? "page" : undefined} data-new={room.unreadCount ? "" : undefined}>
        <Avatar code={room.avatar} photo={adminPhotoUrl(room.photoUrl)} size={44} />
        <div><strong>{room.name}<small>{room.studentId}</small></strong><p className={s.last}>{room.left ? "채팅방에서 나갔어요" : `${room.lastOfficial ? "보냄: " : ""}${room.lastMessage || "사진이나 파일을 보냈어요"}`}</p></div>
        <span className={s.end}>{room.lastMessageAt ? <time dateTime={room.lastMessageAt}>{roomTime(room.lastMessageAt)}</time> : null}{room.unreadCount ? <b aria-label={`새 답장 ${room.unreadCount}개`}>{room.unreadCount}</b> : null}</span>
      </Link>
    </li>
  );
}

/** 왼쪽은 메시지를 주고받은 학생, 오른쪽은 고른 학생과의 대화다. 새로 보내는 것은 회원 상세에서 시작한다 */
export default function SupportLayout({ children }: { children: ReactNode }) {
  const { memberId } = useParams<{ memberId?: string }>(), [unread, setUnread] = useState(false), [pages, setPages] = useState(1);
  const { data, error, reload } = useLoad(useCallback(async () => {
    const found = await Promise.all(Array.from({ length: pages }, (_, page) => supportApi.getRooms(unread, page)));
    // 받는 사이에 순서가 바뀌면 같은 학생이 두 쪽에 올 수 있다
    return { unread, rooms: [...new Map(found.flatMap((it) => it.content).map((it) => [it.memberId, it])).values()], totalPages: found[0].page.totalPages };
  }, [unread, pages]));
  useRefresh(reload);
  const rooms = data?.unread === unread ? data.rooms : null, choose = (next: boolean) => { setUnread(next); setPages(1); };
  return (
    <div className={s.work} data-open={memberId ? "" : undefined}>
      <section className={s.list} aria-label="메시지를 주고받은 학생">
        <div className={s.tabs} role="group" aria-label="보일 대화"><Chip selected={!unread} onClick={() => choose(false)}>모두</Chip><Chip selected={unread} onClick={() => choose(true)}>새 답장</Chip></div>
        <div className={s.rows}>
          {!rooms ? error ? <div role="alert"><p>{error}</p><Button variant="default" onClick={() => void reload()}>다시 시도하기</Button></div> : <p role="status">불러오고 있어요</p>
            : rooms.length ? <ul>{rooms.map((it) => <Row key={it.memberId} room={it} open={it.memberId === memberId} />)}</ul>
            : <p>{unread ? "답장을 모두 읽었어요" : "회원 화면에서 학생에게 메시지를 보내면 여기에 보여요"}</p>}
          {rooms && data && data.totalPages > pages ? <div><Button fullWidth variant="default" onClick={() => setPages(pages + 1)}>더 보기</Button></div> : null}
        </div>
      </section>
      <RefreshList value={reload}>{children}</RefreshList>
    </div>
  );
}
