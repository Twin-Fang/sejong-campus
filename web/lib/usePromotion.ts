"use client";

import { useCallback, useEffect, useRef, useState } from "react";
import { ApiError, getPromotion, pressPromotion, type Promotion } from "./api";
import { reasonOf } from "./community";
import { nowOf, sendWithRetry, syncClock, type ServerClock } from "./event";
import { isAwaiting } from "./promotion";
import { toastError } from "./toast";
import { useRecheck, useServerNow } from "./useEvent";

const RESULT_SPREAD_MS = 10_000, RESULT_AGAIN_MS = 30_000, SOLD_OUT_SPREAD_MS = 8000, MAX_TIMEOUT_MS = 2 ** 31 - 1;

/** 이벤트 하나와 나의 참여. 서버에는 화면을 열 때와 누를 때, 결과가 나오는 때에만 묻는다. 여는 순간에는 묻지 않고 스스로 열린다 */
export function usePromotion(id: string) {
  const [found, setFound] = useState<{ promotion: Promotion; clock: ServerClock } | null>(null), [failure, setFailure] = useState<unknown>(null);
  const [pressing, setPressing] = useState(false), [problem, setProblem] = useState(""), busy = useRef(false), turn = useRef(0);
  const refresh = useCallback(async () => {
    const mine = ++turn.current;
    try {
      const promotion = await getPromotion(id);
      if (mine !== turn.current) return;
      setFound({ promotion, clock: syncClock(promotion.serverTime) });
      setFailure(null);
    } catch (err) {
      if (mine === turn.current) setFailure(err);
      throw err;
    }
  }, [id]);
  // 뒤에서 다시 읽다가 실패하면 보던 화면을 그대로 둔다
  const refreshQuietly = useCallback(() => refresh().catch(() => {}), [refresh]);
  useEffect(() => { void refreshQuietly(); }, [refreshQuietly]);
  const promotion = found?.promotion ?? null, clock = found?.clock ?? null;
  const now = useServerNow(clock, promotion?.startsAt, refreshQuietly);
  useRecheck(clock, promotion?.kind === "FIRST_COME" && !promotion.mine ? promotion.startsAt : undefined, refreshQuietly);

  // 조건을 채우러 다녀왔거나 오래 가려 둔 화면은 다시 볼 때 새로 받는다
  const waiting = promotion !== null && promotion.stage !== "ENDED" && !promotion.conditionMet;
  useEffect(() => {
    if (!waiting) return;
    const again = () => { if (document.visibilityState === "visible") void refreshQuietly(); };
    document.addEventListener("visibilitychange", again);
    return () => document.removeEventListener("visibilitychange", again);
  }, [waiting, refreshQuietly]);
  const resultAt = promotion && isAwaiting(promotion) ? promotion.announceAt : null;
  useEffect(() => {
    if (!resultAt || !clock) return;
    const left = Date.parse(resultAt) - nowOf(clock);
    if (left > MAX_TIMEOUT_MS) return;
    // 모두 같은 순간에 묻지 않게 흩는다
    const timer = setTimeout(refreshQuietly, (left > 0 ? left + 1000 : RESULT_AGAIN_MS) + Math.random() * RESULT_SPREAD_MS);
    return () => clearTimeout(timer);
  }, [resultAt, clock, refreshQuietly]);

  /** 선착순으로 받는다. 여러 번 눌러도 답이 올 때까지 한 번만 보낸다 */
  async function press(): Promise<void> {
    if (busy.current) return;
    busy.current = true;
    setPressing(true);
    setProblem("");
    try {
      const { state } = await sendWithRetry(() => pressPromotion(id), () => getPromotion(id));
      if (state === "WON") await refreshQuietly();
      else {
        // 몰리는 때라 먼저 알리고, 누가 받았는지는 흩어져서 다시 받는다
        turn.current++;
        setFound((it) => it && { ...it, promotion: { ...it.promotion, stage: "ENDED", soldOut: true } });
        setTimeout(refreshQuietly, 2000 + Math.random() * SOLD_OUT_SPREAD_MS);
      }
    } catch (err) {
      setProblem(reasonOf(err));
      if (err instanceof ApiError && err.status < 429) void refreshQuietly();
    } finally {
      busy.current = false;
      setPressing(false);
    }
  }
  /** 바꾸는 요청을 보내고 이벤트를 다시 읽는다 */
  async function change(action: () => Promise<unknown>): Promise<boolean> {
    try {
      await action();
    } catch (err) {
      toastError(reasonOf(err));
      void refreshQuietly();
      return false;
    }
    await refreshQuietly();
    return true;
  }
  return { promotion, now, failure: promotion ? null : failure, pressing, problem, press, change, refresh: refreshQuietly };
}
