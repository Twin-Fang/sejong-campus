"use client";

import { useState } from "react";
import { claimMission, getMe } from "./api";
import { reasonOf } from "./community";
import { flyCoins } from "./flyCoins";
import { useSetMe } from "./me";
import { setMissionBoard } from "./missions";
import { toast, toastError } from "./toast";

/** 끝낸 미션이나 크레딧 이벤트의 크레딧을 받는다. id가 null이면 모두 받는다. from은 동전이 날아오르는 자리다 */
export function useMissionClaim() {
  const setMe = useSetMe(), [busy, setBusy] = useState(false);
  async function claim(id: string | null, from: DOMRect): Promise<void> {
    setBusy(true);
    try {
      const { amount, board } = await claimMission(id);
      if (amount) await flyCoins(from);
      setMissionBoard(board);
      toast(amount ? `${amount.toLocaleString("ko-KR")} 크레딧을 받았어요.` : "이미 받았거나 끝난 미션이에요.", amount ? "done" : "undone");
      // 남은 크레딧과 받고 쓴 내역을 다시 받는다
      const me = await getMe();
      if (me) setMe(me);
    } catch (err) {
      toastError(reasonOf(err));
    } finally {
      setBusy(false);
    }
  }
  return { busy, claim };
}
