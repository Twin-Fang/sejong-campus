import { useState } from "react";
import { playHit } from "@/components/Icon";
import { attempt } from "./community";

/** 좋아요나 스크랩처럼 켜고 끄는 것. 누르면 바로 바뀌고 요청이 실패하면 되돌린다. total은 내가 바꾼 것까지 더한 수다. */
export function useToggle(first: boolean, count: number, save: (on: boolean) => Promise<unknown>) {
  const [on, setOn] = useState(first), [busy, setBusy] = useState(false);
  async function toggle(e: React.MouseEvent<HTMLButtonElement>) {
    playHit(e.currentTarget);
    if (busy) return;
    setBusy(true);
    setOn(!on);
    if (!(await attempt(() => save(!on)))) setOn(on);
    setBusy(false);
  }
  return { on, total: count + Number(on) - Number(first), toggle };
}
