"use client";

import { useState } from "react";
import { Sent } from "@/components/emoticon/Sent";
import { Icon } from "@/components/Icon";
import { unpinChat, type ChatPin, type ChatRoom } from "@/lib/api";
import { previewOf, shortName } from "@/lib/chat";
import { attempt } from "@/lib/community";
import { toast } from "@/lib/toast";
import s from "./chat.module.css";
import { Documents, Photos } from "./Files";

/** 방 위에 고정한 공지. 누르면 모두 보이고, 방에 있는 누구나 내릴 수 있다 */
export function Pinned({ pin: { message, pinnedBy }, room }: { pin: ChatPin; room: ChatRoom }) {
  const [open, setOpen] = useState(false), [busy, setBusy] = useState(false);
  async function unpin() {
    setBusy(true);
    if (await attempt(() => unpinChat(room.id))) toast("고정한 공지를 내렸어요", "undone");
    setBusy(false);
  }
  return (
    <section className={s.pin} data-open={open ? "" : undefined} aria-label="고정한 공지">
      <button type="button" aria-expanded={open} onClick={() => setOpen(!open)}>
        <Icon name="horn" size={18} />
        <span><strong className={open ? undefined : s.clip}>{open && message.text ? message.text : previewOf(message)}</strong>{open ? <small>{shortName(room.kind, pinnedBy)} 님이 고정했어요</small> : null}</span>
        <Icon name="down" size={20} />
      </button>
      {open ? <div><Photos message={message} /><Documents message={message} />{message.emoticon ? <Sent emoticon={message.emoticon} /> : null}{room.closed ? null : <button type="button" className={s.unpin} disabled={busy} onClick={() => void unpin()}>공지 내리기</button>}</div> : null}
    </section>
  );
}
