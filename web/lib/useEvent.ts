"use client";

import { useCallback, useEffect, useRef, useState } from "react";
import { ApiError, getEvent, type EntryEvent } from "./api";
import { reasonOf } from "./community";
import { applyWithRetry, hasDrifted, nowOf, syncClock, type ServerClock } from "./event";
import { toastError } from "./toast";

const RESYNC_GAP_MS = 5000, REVISIT_GAP_MS = 10_000, RESULT_SPREAD_MS = 20_000, RESULT_AGAIN_MS = 60_000, MAX_TIMEOUT_MS = 2 ** 31 - 1;
const RECHECK_FROM_MS = 30 * 60_000, RECHECK_TO_MS = 2 * 60_000;

/** 서버에 맞춘 지금. 초가 바뀔 때와 opensAt에 다시 그린다. 시계가 벌어지면 onDrift로 다시 맞추게 한다 */
export function useServerNow(clock: ServerClock | null, opensAt: string | undefined, onDrift: () => void): number {
  const [now, setNow] = useState(0);
  useEffect(() => {
    if (!clock) return;
    let timer: ReturnType<typeof setTimeout>, askedAt = -RESYNC_GAP_MS;
    const tick = () => {
      clearTimeout(timer);
      if (hasDrifted(clock) && performance.now() - askedAt > RESYNC_GAP_MS) { askedAt = performance.now(); onDrift(); }
      const at = nowOf(clock);
      setNow(at);
      const left = opensAt ? Date.parse(opensAt) - at : 0, second = 1000 - (at % 1000);
      timer = setTimeout(tick, (left > 0 ? Math.min(left, second) : second) + 1);
    };
    timer = setTimeout(tick, 0);
    // 가려진 탭의 타이머는 늦게 울린다. 다시 볼 때 바로 맞춘다
    document.addEventListener("visibilitychange", tick);
    return () => { clearTimeout(timer); document.removeEventListener("visibilitychange", tick); };
  }, [clock, opensAt, onDrift]);
  return Math.max(now, clock?.server ?? 0);
}

/** 서버는 신청할 수 있는지 확인한 것을 한 시간만 기억한다. 일찍 열어 둔 화면은 여는 순간에 몰리지 않게 그 전에 흩어져 한 번 더 확인한다 */
export function useRecheck(clock: ServerClock | null, opensAt: string | undefined, recheck: () => void): void {
  useEffect(() => {
    if (!opensAt || !clock) return;
    const left = Date.parse(opensAt) - nowOf(clock) - RECHECK_FROM_MS;
    if (left <= 0 || left > MAX_TIMEOUT_MS) return;
    const timer = setTimeout(recheck, left + Math.random() * (RECHECK_FROM_MS - RECHECK_TO_MS));
    return () => clearTimeout(timer);
  }, [opensAt, clock, recheck]);
}

/** 행사 하나와 내 신청. 서버에는 화면을 열 때와 누를 때만 묻는다. 결과가 바뀔 수 있는 때(다시 볼 때, 추첨 결과가 나오는 때)에만 한 번씩 더 읽는다 */
export function useEvent(id: string) {
  const [found, setFound] = useState<{ event: EntryEvent; clock: ServerClock } | null>(null), [failure, setFailure] = useState<unknown>(null);
  const [applying, setApplying] = useState(false), [problem, setProblem] = useState(""), busy = useRef(false), turn = useRef(0), loadedAt = useRef(0);
  const refresh = useCallback(async () => {
    const mine = ++turn.current;
    try {
      const event = await getEvent(id), clock = syncClock(event.serverTime);
      if (mine !== turn.current) return;
      loadedAt.current = performance.now();
      setFound({ event, clock });
      setFailure(null);
    } catch (err) {
      if (mine === turn.current) setFailure(err);
      throw err;
    }
  }, [id]);
  // 뒤에서 다시 읽다가 실패하면 보던 화면을 그대로 둔다
  const refreshQuietly = useCallback(() => { refresh().catch(() => {}); }, [refresh]);
  useEffect(refreshQuietly, [refreshQuietly]);
  const now = useServerNow(found?.clock ?? null, found?.event.opensAt, refreshQuietly);

  const event = found?.event, clock = found?.clock, state = event?.entry?.state, resultAt = event?.resultAt;
  useEffect(() => {
    if (state !== "APPLIED" && state !== "WAITING" && state !== "WON") return;
    const again = () => { if (document.visibilityState === "visible" && performance.now() - loadedAt.current > REVISIT_GAP_MS) refreshQuietly(); };
    document.addEventListener("visibilitychange", again);
    return () => document.removeEventListener("visibilitychange", again);
  }, [state, refreshQuietly]);
  useEffect(() => {
    if (state !== "APPLIED" || !resultAt || !clock) return;
    const left = Date.parse(resultAt) - nowOf(clock);
    if (left > MAX_TIMEOUT_MS) return;
    // 모두 같은 순간에 묻지 않게 흩는다
    const timer = setTimeout(refreshQuietly, (left > 0 ? left : RESULT_AGAIN_MS) + Math.random() * RESULT_SPREAD_MS);
    return () => clearTimeout(timer);
  }, [state, resultAt, clock, refreshQuietly]);

  useRecheck(clock ?? null, state ? undefined : event?.opensAt, refreshQuietly);

  /** 신청한다. 여러 번 눌러도 답이 올 때까지 한 번만 보낸다 */
  async function apply(): Promise<void> {
    if (busy.current) return;
    busy.current = true;
    setApplying(true);
    setProblem("");
    try {
      const { state: result, number, waitingOrder } = await applyWithRetry(id);
      // 신청이 몰리는 때라 행사를 다시 읽지 않고 받은 답으로 그린다. 전에 신청한 사람이면 그사이 바뀌었을 수 있어 다시 읽는다
      if (!result) await refresh();
      else {
        turn.current++;
        setFound((it) => it && { ...it, event: { ...it.event, entry: { state: result, number, waitingOrder, receiveBy: result === "WON" ? it.event.receiveBy : null, receivedAt: null } } });
      }
    } catch (err) {
      setProblem(reasonOf(err));
      // 그사이 마감하거나 취소한 행사면 화면도 그 상태로 바꾼다
      if (err instanceof ApiError && err.status < 429) refreshQuietly();
    } finally {
      busy.current = false;
      setApplying(false);
    }
  }
  /** 바꾸는 요청을 보내고 행사를 다시 읽는다 */
  async function change(action: () => Promise<unknown>): Promise<boolean> {
    try {
      await action();
    } catch (err) {
      toastError(reasonOf(err));
      refreshQuietly();
      return false;
    }
    refreshQuietly();
    return true;
  }
  return { event: event ?? null, now, failure: event ? null : failure, applying, problem, apply, change, refresh: refreshQuietly };
}
