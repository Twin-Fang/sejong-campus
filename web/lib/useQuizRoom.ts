"use client";

import { useCallback, useEffect, useRef, useState } from "react";
import { ApiError, getQuizPulse, getQuizRoom, leaveQuizRoom, sendQuizHostPulse, type QuizPulse, type QuizRoom } from "./api";

const PULSE_MS = 1000, AGAIN_MS = 250, LOST_AFTER = 3, STUCK_MS = 5000;
/** 서버가 끊긴 방장을 기다리는 시간 */
const WAIT_MS = 3 * 60_000;
type Beat = Pick<QuizPulse, "playerCount" | "answeredCount" | "watcherCount" | "hostDeadline">;

/** 1초마다 부른다. 가려진 탭은 브라우저가 타이머를 1분에 한 번까지 늦춰서, 멈추면 안 되는 방장의 것은 워커에서 잰다 */
function everySecond(run: () => void, hidden: boolean): () => void {
  if (!hidden) {
    const timer = setInterval(run, PULSE_MS);
    return () => clearInterval(timer);
  }
  const url = URL.createObjectURL(new Blob([`setInterval(() => postMessage(0), ${PULSE_MS})`], { type: "text/javascript" })), worker = new Worker(url);
  worker.onmessage = run;
  return () => { worker.terminate(); URL.revokeObjectURL(url); };
}

/**
 * 함께 푸는 퀴즈 방 하나. 1초마다 방이 바뀌었는지만 묻고 바뀌었을 때만 새로 받는다. 문제가 시작하고 끝나는 때에는 묻지 않고 바로 받는다.
 * 방장의 화면이 묻는 것은 방장이 보고 있다는 신호이기도 하다
 */
export function useQuizRoom(id: string, signedIn: boolean) {
  const [room, setRoom] = useState<QuizRoom | null>(null), [failure, setFailure] = useState<unknown>(null), [beat, setBeat] = useState<Beat | null>(null);
  /** 서버에 닿지 않을 때, 방장이면 언제까지 이으면 되는지(서버 시각) */
  const [lostUntil, setLostUntil] = useState<number | null>(null), [watcherId] = useState(() => crypto.randomUUID());
  const latest = useRef(0), version = useRef<number | null>(null), ahead = useRef(-Infinity), leaving = useRef(false), sending = useRef<Promise<unknown> | null>(null);

  const now = useCallback(() => performance.now() + ahead.current, []);
  // 응답이 늦게 올수록 서버 시각이 뒤처져 보인다. 가장 빨리 온 것이 가장 맞다
  const sync = useCallback((serverTime: string) => { ahead.current = Math.max(ahead.current, Date.parse(serverTime) - performance.now()); }, []);
  const show = useCallback((next: QuizRoom) => {
    sync(next.now);
    version.current = next.version;
    setRoom(next);
    setBeat(next);
    setFailure(null);
  }, [sync]);
  /** 방장이 누른 일의 답으로 온 방. 먼저 보낸 물음의 답은 버린다 */
  const put = useCallback((next: QuizRoom) => { latest.current++; show(next); }, [show]);
  const refresh = useCallback(async () => {
    const mine = ++latest.current;
    try {
      const next = await getQuizRoom(id, signedIn);
      if (mine === latest.current) show(next);
    } catch (err) {
      if (mine === latest.current) setFailure(err);
    }
  }, [id, signedIn, show]);

  const host = room?.host ?? false, watching = !room?.joined, loaded = room !== null;
  const over = room?.phase === "CLOSED" || (failure instanceof ApiError && [400, 404].includes(failure.status));
  useEffect(() => { void Promise.resolve().then(refresh); }, [refresh]);
  useEffect(() => {
    if (over || !loaded) return;
    let alive = true, misses = 0, startedAt = -Infinity, seenAt = now();
    const pulse = async () => {
      if (leaving.current || (!host && document.hidden) || (sending.current && performance.now() - startedAt < STUCK_MS)) return;
      startedAt = performance.now();
      const asked = host ? sendQuizHostPulse(id) : getQuizPulse(id, watching ? watcherId : undefined);
      sending.current = asked;
      try {
        const next = await asked;
        if (!alive) return;
        misses = 0;
        sync(next.now);
        seenAt = now();
        setLostUntil(null);
        setBeat(next);
        if (next.version !== version.current) await refresh();
      } catch (err) {
        if (!alive) return;
        if (err instanceof ApiError && err.status === 404) return setFailure(err);
        if (++misses >= LOST_AFTER) setLostUntil(seenAt + WAIT_MS);
      } finally {
        if (sending.current === asked) sending.current = null;
      }
    };
    const back = () => { if (!document.hidden) void pulse(); };
    const stop = everySecond(() => void pulse(), host);
    document.addEventListener("visibilitychange", back);
    void pulse();
    return () => { alive = false; stop(); document.removeEventListener("visibilitychange", back); };
  }, [id, host, watching, loaded, over, watcherId, now, sync, refresh]);

  // 모두의 화면이 같은 때에 넘어가게 시작하고 끝나는 시각에 바로 받는다. 서버가 아직 넘어가지 않았으면 곧 다시 받는다
  useEffect(() => {
    const at = room?.phase === "READY" ? room.question!.startsAt : room?.phase === "QUESTION" ? room.question!.endsAt : null;
    if (!at) return;
    const left = Date.parse(at) - now(), timer = setTimeout(() => void refresh(), left > 0 ? left : AGAIN_MS);
    return () => clearTimeout(timer);
  }, [room, now, refresh]);

  /** 방에서 나간다. 방장이면 잠깐 나가기라, 늦게 닿은 신호가 돌아온 것으로 읽히지 않게 먼저 멈춘다 */
  const leave = useCallback(async () => {
    leaving.current = true;
    await sending.current?.catch(() => {});
    try {
      await leaveQuizRoom(id);
    } catch (err) {
      leaving.current = false;
      throw err;
    }
  }, [id]);
  return { room, beat, failure, lostUntil, now, put, refresh, leave };
}
