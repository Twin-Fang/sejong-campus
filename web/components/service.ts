import type { SolidName } from "./TabIcon";
import { useSyncExternalStore } from "react";
import { CLUBS } from "@/app/(app)/clubs/service";
import { COMMUNITY } from "@/app/(app)/community/service";
import { MARKET } from "@/app/(app)/market/service";
import type { ChatDomain } from "@/lib/api";
import type { IconName } from "./Icon";
import { isPlace } from "./Nav";

export type Tab = {
  href: string; label: string; icon: IconName;
  /** 본체 하단 메뉴의 면 그림. 있으면 [icon] 대신 그린다 */
  solid?: SolidName;
  /** 넓은 화면의 이름. 서비스 이름이 바로 옆에 있어 첫 탭이 같은 말을 되풀이할 때 쓴다 */
  wideLabel?: string;
  /** 어느 탭의 주소도 아닌 하위 화면(글 상세와 글쓰기)에서 켜 둘 탭. 없으면 첫 탭이다 */
  inner?: boolean;
  /** 이 탭에 딸린 다른 주소. 서비스의 첫 주소 밖에 있어도 이 서비스의 화면이 된다 */
  also?: string[];
  /** 이 서비스의 채팅 목록이면 새 메시지가 있을 때 점을 찍고, 이 서비스 안에서 실시간 연결을 유지한다 */
  chat?: ChatDomain;
};

/** 자기 이름과 메뉴를 가진 큰 서비스. 첫 탭의 주소 아래가 모두 이 서비스의 화면이다 */
export type Service = {
  name: string; tabs: Tab[];
  /** 들어올 때 이름 옆에 보이는 그림 */
  icon: IconName;
  /** 본체의 갈래. 다른 서비스에서 나오면 이 서비스로도 돌아온다 */
  branch?: boolean;
};

const SERVICES: Service[] = [CLUBS, MARKET, COMMUNITY];

/** 그 주소가 속한 서비스. 본체의 화면이면 undefined */
export const serviceOf = (path: string) => SERVICES.find((it) => [it.tabs[0].href, ...it.tabs.flatMap((tab) => tab.also ?? [])].some((href) => isPlace(path, href)));

function isTab({ href, also = [] }: Tab, path: string, search: string): boolean {
  const [place, query] = href.split("?");
  return (query ? path === place && search === query : isPlace(path, place)) || also.some((it) => isPlace(path, it));
}

/** 메뉴에서 켤 자리. search는 주소의 ? 뒤다 */
export function serviceTab({ tabs }: Service, path: string, search: string): number {
  const at = tabs.findIndex((it, i) => i > 0 && isTab(it, path, search));
  if (tabs[0].also?.some((it) => isPlace(path, it))) return 0;
  if (at > 0) return at;
  return path.startsWith(`${tabs[0].href}/`) ? Math.max(tabs.findIndex((it) => it.inner), 0) : 0;
}

// 새 소식이 있는 탭의 주소. 서비스가 알려 주고 틀은 점만 찍는다
let dots: readonly string[] = [];
const listeners = new Set<() => void>();
const subscribe = (listener: () => void) => { listeners.add(listener); return () => { listeners.delete(listener); }; };
const getDots = () => dots;

export function setTabDot(href: string, on: boolean): void {
  if (dots.includes(href) === on) return;
  dots = on ? [...dots, href] : dots.filter((it) => it !== href);
  listeners.forEach((listener) => listener());
}
export const useTabDots = () => useSyncExternalStore(subscribe, getDots, getDots);
