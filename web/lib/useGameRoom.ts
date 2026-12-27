"use client";

import { useCallback, useEffect, useRef, useState } from "react";
import { ApiError, getGamePulse, getGameRoom, type GameRoom } from "./api";
import { nowOf, syncClock, type ServerClock } from "./event";

const PULSE_MS = 1000, AGAIN_MS = 250, LOST_AFTER = 3;
type Seen = { room: GameRoom; clock: ServerClock };

/**
 * 같이 하는 방 하나. 1초마다 방이 바뀌었는지만 묻고 바뀌었을 때만 새로 받는다. 돌리기 시작하면 서버가 정한 때에 모두가 함께 결과를 받아,
 * 서버 시각에 맞춰 같은 자리에서 움직인다. 끊겼다가 돌아오면 지금 상태를 다시 받는다
 */
export function useGameRoom(id: string, signedIn: boolean) {
  const [seen, setSeen] = useState<Seen | null>(null), [failure, setFailure] = useState<unknown>(null), [lost, setLost] = useState(false), [watcherCount, setWatcherCount] = useState(0);
  const [moving, setMoving] = useState<{ number: number; elapsed: () => number } | null>(null);
  /** 다 움직여서 결과를 보인 번호 */
  const [shown, setShown] = useState(0), [watcherId] = useState(() => crypto.randomUUID()), latest = useRef(0), known = useRef<GameRoom | null>(null);

  const put = useCallback((room: GameRoom) => {
    // 늦게 온 이전 응답은 버린다
    const old = known.current;
    if (old && (room.version < old.version || (room.version === old.version && old.spin?.result && !room.spin?.result))) return;
    const clock = syncClock(room.now);
    const { spin } = room, ended = !spin || Date.parse(spin.endsAt) <= clock.server;
    // 다 돌고 난 뒤에 들어왔으면 움직이지 않고 바로 보인다
    setShown((it) => Math.max(it, ended ? room.spinCount : spin.number - 1));
    setMoving((it) => (ended || !spin.result ? null : it?.number === spin.number ? it : { number: spin.number, elapsed: () => nowOf(clock) - Date.parse(spin.startsAt) }));
    known.current = room;
    setSeen({ room, clock });
    setWatcherCount(room.watcherCount);
    setFailure(null);
  }, []);
  const refresh = useCallback(async () => {
    const mine = ++latest.current;
    try {
      const room = await getGameRoom(id, signedIn);
      if (mine === latest.current) put(room);
    } catch (err) {
      if (mine === latest.current) setFailure(err);
    }
  }, [id, signedIn, put]);

  const joined = seen?.room.joined ?? false, over = seen?.room.closed === true || (failure instanceof ApiError && failure.status === 404);
  useEffect(() => {
    let alive = true, misses = 0, timer: ReturnType<typeof setTimeout>;
    const pulse = async () => {
      if (document.visibilityState !== "visible") return;
      try {
        const beat = await getGamePulse(id, joined ? undefined : watcherId);
        if (!alive) return;
        misses = 0;
        setLost(false);
        setWatcherCount(beat.watcherCount);
        if (beat.version !== known.current?.version || beat.closed !== known.current?.closed) await refresh();
      } catch (err) {
        if (!alive) return;
        if (err instanceof ApiError && err.status === 404) return setFailure(err);
        if (++misses >= LOST_AFTER) setLost(true);
      }
      if (alive) timer = setTimeout(pulse, PULSE_MS);
    };
    const again = () => { clearTimeout(timer); if (document.visibilityState === "visible") void refresh().then(() => { if (alive) { clearTimeout(timer); timer = setTimeout(pulse, PULSE_MS); } }); };
    if (over) return;
    timer = setTimeout(known.current ? pulse : again, 0);
    document.addEventListener("visibilitychange", again);
    return () => { alive = false; clearTimeout(timer); document.removeEventListener("visibilitychange", again); };
  }, [id, joined, over, watcherId, refresh]);

  // 결과는 돌기 시작한 뒤에야 받을 수 있다
  const spin = seen?.room.spin ?? null, waiting = spin !== null && !spin.result;
  useEffect(() => {
    if (!waiting || !seen || over) return;
    const left = Date.parse(seen.room.spin!.startsAt) - nowOf(seen.clock);
    let alive = true, timer = setTimeout(ask, left > 0 ? left : AGAIN_MS);
    // 받지 못하면 방이 바뀌지 않아 다시 묻는 곳이 없으니, 받을 때까지 1초마다 다시 묻는다
    async function ask() {
      await refresh();
      if (alive) timer = setTimeout(ask, PULSE_MS);
    }
    return () => { alive = false; clearTimeout(timer); };
  }, [waiting, seen, over, refresh]);
  const finish = useCallback(() => { setShown(known.current?.spinCount ?? 0); setMoving(null); }, []);
  return { room: seen?.room ?? null, failure, lost, watcherCount, shown, moving, waiting, put, refresh, finish };
}
