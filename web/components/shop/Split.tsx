"use client";

import { useSyncExternalStore, type ComponentProps, type ReactNode } from "react";
import { HAS_MAP, KakaoMap } from "./KakaoMap";
import s from "./shop.module.css";

const WIDE = "(min-width: 1001px)";
const watch = (changed: () => void) => { const query = matchMedia(WIDE); query.addEventListener("change", changed); return () => query.removeEventListener("change", changed); };
/** 지도를 옆에 둘 만큼 넓은지. 지도를 두 번 만들지 않게 한 곳에서만 그린다 */
export const useWide = () => useSyncExternalStore(watch, () => matchMedia(WIDE).matches, () => false);

/** 넓은 화면은 왼쪽에 내용, 오른쪽에 지도를 둔다. 좁은 화면의 지도는 내용 안에 따로 두고, 키가 없으면 내용만 가운데에 보인다 */
export function Split({ map, children }: { map: Omit<ComponentProps<typeof KakaoMap>, "className">; children: ReactNode }) {
  const wide = useWide();
  if (!HAS_MAP || !wide) return <div className={s.page}>{children}</div>;
  return <div className={s.split}><div className={s.side}>{children}</div><KakaoMap {...map} className={s.beside} /></div>;
}
