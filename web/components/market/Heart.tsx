"use client";

import { useState } from "react";
import { Icon, playHit } from "@/components/Icon";
import { setLike, type MarketItem } from "@/lib/api";
import { attempt } from "@/lib/community";
import n from "./item.module.css";

/** 바뀐 관심. 글의 다른 값은 그대로다 */
export type Liked = Pick<MarketItem, "liked" | "likeCount">;

/** 관심. 누르면 바로 바뀌고 요청이 실패하면 되돌린다. 값은 부른 쪽이 갖고 있다 */
export function Heart({ item: { id, title, liked, likeCount }, size, onChange }: { item: MarketItem; size: number; onChange: (next: Liked) => void }) {
  const [busy, setBusy] = useState(false);
  async function toggle(e: React.MouseEvent<HTMLButtonElement>) {
    playHit(e.currentTarget);
    if (busy) return;
    setBusy(true);
    onChange({ liked: !liked, likeCount: likeCount + (liked ? -1 : 1) });
    if (!(await attempt(() => setLike({ kind: "posts", id }, !liked)))) onChange({ liked, likeCount });
    setBusy(false);
  }
  return <button type="button" className={`${n.heart} hit`} aria-pressed={liked} aria-label={`${title} 관심`} onClick={toggle}><Icon name="heart" size={size} /></button>;
}
