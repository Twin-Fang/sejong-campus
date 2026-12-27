"use client";

import { useEffect, useRef, useState } from "react";
import { createPortal } from "react-dom";
import { Icon } from "@/components/Icon";
import { loadSdk, SCHOOL, type MapObject, type Sdk } from "@/lib/kakao";
import { kindOf, type Pin } from "@/lib/shop";
import s from "./shop.module.css";

/** 카카오맵 위에 고른 가게 하나를 찍는다. 고르기 전에는 학교를 보인다 */
export function KakaoMap({ pin, className }: { pin: Pin | null; className: string }) {
  const box = useRef<HTMLDivElement>(null), [ready, setReady] = useState<{ sdk: Sdk; map: MapObject } | null>(null), [failed, setFailed] = useState(false), [spot, setSpot] = useState<HTMLElement | null>(null);
  useEffect(() => {
    let alive = true;
    loadSdk().then((sdk) => {
      if (alive && box.current) setReady({ sdk, map: new sdk.Map(box.current, { center: new sdk.LatLng(SCHOOL.latitude, SCHOOL.longitude), level: 4 }) });
    }, () => { if (alive) setFailed(true); });
    return () => { alive = false; };
  }, []);
  const { latitude, longitude } = pin ?? {};
  useEffect(() => {
    if (!ready || latitude === undefined || longitude === undefined) return;
    const { sdk, map } = ready, at = new sdk.LatLng(latitude, longitude), el = document.createElement("div");
    const overlay = new sdk.CustomOverlay({ map, position: at, content: el, yAnchor: 1 });
    map.setLevel(3);
    map.setCenter(at);
    // eslint-disable-next-line react-hooks/set-state-in-effect -- 카카오가 만든 자리에 핀을 그리려면 자리가 먼저 있어야 한다
    setSpot(el);
    return () => overlay.setMap(null);
  }, [ready, latitude, longitude]);
  const zoom = (by: number) => ready?.map.setLevel(ready.map.getLevel() + by, { animate: true });
  if (failed) return <p className={`${s.mapFailed} ${className}`} role="status">지금은 지도를 불러오지 못했어요. 카카오맵에서 볼 수 있어요.</p>;
  return (
    <div className={`${s.map} ${className}`} role="region" aria-label="지도">
      <div ref={box} />
      <div className={s.zoom}><button type="button" aria-label="크게 보기" onClick={() => zoom(-1)}><Icon name="plus" size={20} /></button><button type="button" aria-label="작게 보기" onClick={() => zoom(1)}><Icon name="minus" size={20} /></button></div>
      {pin ? null : <p className={s.mapHint}>가게를 고르면 여기에 핀을 찍어 드려요.</p>}
      {pin && spot ? createPortal(<div className={s.pin} data-deal={pin.deal || undefined}><b>{pin.name}</b><i><Icon name={kindOf(pin.kind).icon} size={18} /></i></div>, spot) : null}
    </div>
  );
}
