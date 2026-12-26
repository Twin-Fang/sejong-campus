"use client";

import { useEffect, useRef, useState } from "react";
import { findPlace, knownPlace, type Place, type PlaceKey } from "@/lib/kakao";

/** 가게의 이름과 주소, 위치를 카카오맵에서 불러온다. 불러오는 동안은 undefined, 찾지 못했으면 null이다. 목록에서는 화면에 보이는 줄만 찾게 when을 준다 */
export function usePlace(shop: PlaceKey | null, when = true): Place | null | undefined {
  const placeId = shop?.placeId, query = shop?.query, key = `${placeId} ${query}`, [found, setFound] = useState<{ key: string; place: Place | null } | null>(null);
  const kept = shop ? knownPlace(shop) : null, needed = when && kept === undefined;
  useEffect(() => {
    if (!needed || !placeId || !query) return;
    let alive = true;
    const done = (place: Place | null) => { if (alive) setFound({ key, place }); };
    // 카카오맵이 답하지 못한 것은 기억하지 않아 다음에 다시 찾는다
    findPlace({ placeId, query }).then(done, () => done(null));
    return () => { alive = false; };
  }, [needed, placeId, query, key]);
  return kept !== undefined ? kept : found?.key === key ? found.place : undefined;
}

/** 화면에 한 번이라도 보였는지 */
export function useSeen<T extends Element>() {
  const ref = useRef<T>(null), [seen, setSeen] = useState(false);
  useEffect(() => {
    if (seen || !ref.current) return;
    const watcher = new IntersectionObserver(([it]) => { if (it.isIntersecting) setSeen(true); });
    watcher.observe(ref.current);
    return () => watcher.disconnect();
  }, [seen]);
  return [ref, seen] as const;
}
