"use client";

import { useLayoutEffect, useRef, useState } from "react";
import { Sheet } from "@/components/community/Sheet";
import { Icon } from "@/components/Icon";
import { pinChatMessage, reportChatMessage, type ChatMessage } from "@/lib/api";
import { attempt, REASONS } from "@/lib/community";
import { toast, toastError } from "@/lib/toast";
import s from "./chat.module.css";

/** 메시지를 신고하는 까닭 고르기 */
export function ReportSheet({ message, onClose }: { message: ChatMessage; onClose: () => void }) {
  const [busy, setBusy] = useState(false);
  async function report(reason: (typeof REASONS)[number]["value"]) {
    setBusy(true);
    if (await attempt(() => reportChatMessage(message, reason))) { onClose(); toast("신고했어요. 확인할게요."); }
    else setBusy(false);
  }
  return (
    <Sheet title="왜 신고해요?" desc="누가 신고했는지는 다른 학생에게 알리지 않아요." onClose={onClose}>
      {REASONS.map((it) => <button key={it.value} type="button" disabled={busy} onClick={() => void report(it.value)}>{it.label}</button>)}
    </Sheet>
  );
}

/** 메뉴를 띄울 화면의 자리 */
export type Spot = { x: number; y: number };
const EDGE = 8;
/** 휴대폰 폭에서 메뉴와 말풍선의 사이, 내 말의 오른쪽 끝과 상대 말의 왼쪽 끝 */
const GAP = 5, MINE_RIGHT = 20, OTHER_LEFT = 64;

/** 메시지 하나로 할 일: 복사, 답장, 공지로 고정, 신고. 누른 자리에 뜨고, 휴대폰 폭에서는 말풍선의 아래나 위에 뜬다. 카드로 보이는 메시지는 안내 글뿐이라 복사가 없다. 내 것이나 세종캠퍼스의 것이면 신고가 없고, 더 보낼 수 없는 방이면 답장이 없다. 닫은 방이면 고정도 없다 */
export function MessageMenu({ message, spot, mine, closed, pinned, onReply, onClose }: { message: ChatMessage; spot: Spot; mine: boolean; closed: boolean; pinned: boolean; onReply?: () => void; onClose: () => void }) {
  const ref = useRef<HTMLDialogElement>(null), [reporting, setReporting] = useState(false), [busy, setBusy] = useState(false);
  useLayoutEffect(() => {
    const el = ref.current;
    if (!el) return;
    if (!el.open) el.showModal();
    const bubble = matchMedia("(max-width: 760px)").matches && document.querySelector(`[role="log"] [data-id="${message.id}"] > div > :last-child > :first-child`)?.getBoundingClientRect();
    if (bubble) {
      const below = bubble.bottom + GAP, bottom = innerHeight - EDGE - el.offsetHeight;
      el.style.left = `${mine ? innerWidth - MINE_RIGHT - el.offsetWidth : Math.min(OTHER_LEFT, innerWidth - EDGE - el.offsetWidth)}px`;
      el.style.top = `${below <= bottom ? below : Math.max(EDGE, Math.min(bubble.top - GAP - el.offsetHeight, bottom))}px`;
      return;
    }
    // 화면 끝에 걸리면 반대쪽으로 편다
    const fit = (at: number, size: number, end: number) => Math.max(EDGE, at + size > end - EDGE ? Math.min(at, end - EDGE) - size : at);
    el.style.left = `${fit(spot.x, el.offsetWidth, innerWidth)}px`;
    el.style.top = `${fit(spot.y, el.offsetHeight, innerHeight)}px`;
  }, [spot, mine, message.id]);
  async function pin() {
    setBusy(true);
    if (await attempt(() => pinChatMessage(message))) { onClose(); toast("공지로 고정했어요"); }
    else setBusy(false);
  }
  const copy = () => navigator.clipboard.writeText(message.text).then(() => { onClose(); toast("글을 복사했어요"); }, () => toastError("글을 복사하지 못했어요. 다시 시도해 주세요."));
  function move(e: React.KeyboardEvent) {
    const items = [...ref.current!.querySelectorAll<HTMLElement>("[role=menuitem]")], now = items.indexOf(document.activeElement as HTMLElement);
    const to = { ArrowDown: now + 1, ArrowUp: now - 1, Home: 0, End: -1 }[e.key];
    if (to === undefined) return;
    e.preventDefault();
    items.at(to % items.length)?.focus();
  }
  if (reporting) return <ReportSheet message={message} onClose={onClose} />;
  const close = () => ref.current?.close();
  return (
    <dialog ref={ref} className={s.menu} aria-label="메시지 메뉴" onClose={onClose} onKeyDown={move} onClick={(e) => { if (e.target === ref.current) close(); }} onContextMenu={(e) => { e.preventDefault(); if (e.target === ref.current) close(); }}>
      <div role="menu">
        {message.text && !message.game && !("shared" in message && message.shared) ? <button type="button" role="menuitem" onClick={() => void copy()}>복사<Icon name="copy" size={18} /></button> : null}
        {onReply ? <button type="button" role="menuitem" onClick={() => { onClose(); onReply(); }}>답장<Icon name="reply" size={18} /></button> : null}
        {pinned || closed ? null : <button type="button" role="menuitem" disabled={busy} onClick={() => void pin()}>공지<Icon name="horn" size={18} /></button>}
        {mine || message.official ? null : <button type="button" role="menuitem" onClick={() => setReporting(true)}>신고<Icon name="alert" size={18} /></button>}
      </div>
    </dialog>
  );
}
