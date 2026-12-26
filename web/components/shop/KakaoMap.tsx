"use client";

import { useEffect, useRef, useState } from "react";
import { createPortal } from "react-dom";
import { Icon } from "@/components/Icon";
import type { ShopSpot } from "@/lib/api";
import { kindOf, type Pin } from "@/lib/shop";
import s from "./shop.module.css";

/** 카카오맵 JavaScript 키. 없으면 지도 자리를 보이지 않는다 */
const KEY = process.env.NEXT_PUBLIC_KAKAO_MAP_KEY;
export const HAS_MAP = !!KEY;
// 핀 하나가 차지하는 폭(px). 3단계에서 화면의 1px이 1m이고, 한 단계 멀어질 때마다 두 배가 된다
const PIN = 56;
const SCHOOL = { latitude: 37.5503, longitude: 127.0739 };

// 쓰는 것만 적은 카카오맵 SDK의 모양. https://apis.map.kakao.com/web/documentation/
type LatLng = { getLat(): number; getLng(): number };
type Bounds = { extend(at: LatLng): void; getSouthWest(): LatLng; getNorthEast(): LatLng };
type KakaoMapObject = { setBounds(bounds: Bounds, ...padding: number[]): void; getBounds(): Bounds; setCenter(at: LatLng): void; relayout(): void; getLevel(): number; setLevel(level: number, options?: { animate: boolean }): void };
type Overlay = { setMap(map: KakaoMapObject | null): void; setZIndex(index: number): void };
type Sdk = {
  load(done: () => void): void;
  LatLng: new (latitude: number, longitude: number) => LatLng;
  LatLngBounds: new () => Bounds;
  Map: new (el: HTMLElement, options: { center: LatLng; level: number }) => KakaoMapObject;
  CustomOverlay: new (options: { map: KakaoMapObject; position: LatLng; content: HTMLElement; yAnchor: number; clickable: boolean; zIndex: number }) => Overlay;
  event: { addListener(target: object, type: string, listener: () => void): void; removeListener(target: object, type: string, listener: () => void): void };
};

let loading: Promise<Sdk> | undefined;
/** SDK는 처음 지도를 열 때 한 번만 받는다 */
const loadSdk = () => (loading ??= new Promise<Sdk>((done, fail) => {
  const script = document.createElement("script");
  script.src = `https://dapi.kakao.com/v2/maps/sdk.js?appkey=${KEY}&autoload=false`;
  script.onload = () => { const sdk = (window as unknown as { kakao: { maps: Sdk } }).kakao.maps; sdk.load(() => done(sdk)); };
  script.onerror = () => { loading = undefined; script.remove(); fail(new Error("지도를 불러오지 못했어요")); };
  document.head.append(script);
}));

type Props = {
  pins: Pin[]; selected?: string | null; onSelect?: (id: string) => void;
  /** 지도를 옮기거나 확대한 뒤에 보이는 자리를 준다 */
  onMove?: (spot: ShopSpot) => void;
  /** 핀이 바뀌면 모두 보이게 맞춘다 */
  fit?: boolean; className: string;
};

/** 카카오맵 위에 가게의 핀을 보인다. 핀은 키보드로도 누를 수 있다 */
export function KakaoMap({ pins, selected, onSelect, onMove, fit, className }: Props) {
  const box = useRef<HTMLDivElement>(null), move = useRef(onMove), [ready, setReady] = useState<{ sdk: Sdk; map: KakaoMapObject } | null>(null), [failed, setFailed] = useState(false);
  const [spots, setSpots] = useState<{ pin: Pin; el: HTMLElement; overlay: Overlay }[]>([]);
  useEffect(() => { move.current = onMove; });
  useEffect(() => {
    let alive = true;
    loadSdk().then((sdk) => {
      if (!alive || !box.current) return;
      const map = new sdk.Map(box.current, { center: new sdk.LatLng(SCHOOL.latitude, SCHOOL.longitude), level: 4 });
      const tell = () => { const bounds = map.getBounds(), sw = bounds.getSouthWest(), ne = bounds.getNorthEast(); move.current?.({ bounds: [sw.getLat(), sw.getLng(), ne.getLat(), ne.getLng()].map((it) => +it.toFixed(5)), cell: PIN * 2 ** (map.getLevel() - 3) }); };
      sdk.event.addListener(map, "idle", tell);
      tell();
      setReady({ sdk, map });
    }, () => { if (alive) setFailed(true); });
    return () => { alive = false; };
  }, []);
  useEffect(() => {
    if (!ready) return;
    const { sdk, map } = ready, next = pins.map((pin) => {
      const el = document.createElement("div");
      return { pin, el, overlay: new sdk.CustomOverlay({ map, position: new sdk.LatLng(pin.latitude, pin.longitude), content: el, yAnchor: 1, clickable: true, zIndex: pin.deal ? 2 : 1 }) };
    });
    // eslint-disable-next-line react-hooks/set-state-in-effect -- 카카오가 만든 자리에 핀을 그리려면 자리가 먼저 있어야 한다
    setSpots(next);
    if (fit && pins.length) {
      const bounds = new sdk.LatLngBounds();
      pins.forEach((pin) => bounds.extend(new sdk.LatLng(pin.latitude, pin.longitude)));
      map.setBounds(bounds, 60, 24, 12, 24);
      // 가게가 하나면 너무 가까이 확대된다
      if (pins.length === 1) map.setLevel(3);
    }
    return () => next.forEach(({ overlay }) => overlay.setMap(null));
  }, [ready, pins, fit]);
  useEffect(() => { spots.forEach(({ pin, overlay }) => overlay.setZIndex(pin.id === selected ? 3 : pin.deal ? 2 : 1)); }, [spots, selected]);
  const zoom = (by: number) => ready?.map.setLevel(ready.map.getLevel() + by, { animate: true });
  if (failed) return <p className={`${s.mapFailed} ${className}`} role="status">지금은 지도를 불러오지 못했어요. 목록에서 볼 수 있어요.</p>;
  return (
    <div className={`${s.map} ${className}`} role="region" aria-label="지도">
      <div ref={box} />
      <div className={s.zoom}><button type="button" aria-label="크게 보기" onClick={() => zoom(-1)}><Icon name="plus" size={20} /></button><button type="button" aria-label="작게 보기" onClick={() => zoom(1)}><Icon name="minus" size={20} /></button></div>
      {spots.map(({ pin, el }) => createPortal(
        <button type="button" className={s.pin} data-deal={pin.deal || undefined} data-on={pin.id === selected || undefined} aria-label={pin.name} aria-pressed={pin.id === selected} disabled={!onSelect} onClick={() => onSelect?.(pin.id)}>
          {pin.id === selected ? <b>{pin.name}</b> : null}<i><Icon name={kindOf(pin.kind).icon} size={18} /></i>
        </button>, el, pin.id))}
    </div>
  );
}
