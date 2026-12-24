"use client";

import { useState } from "react";
import { Icon, playHit } from "@/components/Icon";
import { setLike, type CommunityTarget } from "@/lib/api";
import { attempt } from "@/lib/community";

/** 좋아요. 누르면 바로 바뀌고 요청이 실패하면 되돌린다. */
export function LikeButton({ target, liked, count, className, size }: { target: CommunityTarget; liked: boolean; count: number; className: string; size: number }) {
  const [on, setOn] = useState(liked), [busy, setBusy] = useState(false);
  const total = count + Number(on) - Number(liked);
  async function toggle(e: React.MouseEvent<HTMLButtonElement>) {
    playHit(e.currentTarget);
    if (busy) return;
    setBusy(true);
    setOn(!on);
    if (!(await attempt(() => setLike(target, !on)))) setOn(on);
    setBusy(false);
  }
  return <button type="button" className={`${className} hit`} aria-pressed={on} onClick={toggle}><Icon name="heart" size={size} />좋아요{total ? ` ${total}` : ""}</button>;
}
