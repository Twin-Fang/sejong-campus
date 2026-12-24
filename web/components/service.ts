import { CLUBS } from "@/app/(app)/clubs/service";
import { MARKET } from "@/app/(app)/market/service";
import type { IconName } from "./Icon";
import { isPlace } from "./Nav";

/** 자기 이름과 메뉴를 가진 큰 서비스. 첫 탭의 주소 아래가 모두 이 서비스의 화면이다 */
export type Service = { name: string; tabs: { href: string; label: string; icon: IconName; /** 채팅 목록이면 새 메시지가 있을 때 점을 찍고, 이 서비스 안에서 실시간 연결을 유지한다 */ chat?: boolean }[] };

const SERVICES: Service[] = [CLUBS, MARKET];

/** 그 주소가 속한 서비스. 본체의 화면이면 undefined */
export const serviceOf = (path: string) => SERVICES.find((it) => isPlace(path, it.tabs[0].href));

/** 메뉴에서 켤 자리. 첫 탭의 주소는 나머지를 모두 품어서 가장 자세한 주소를 고른다 */
export const serviceTab = (service: Service, path: string) =>
  service.tabs.reduce((best, it, i) => (isPlace(path, it.href) && it.href.length > service.tabs[best].href.length ? i : best), 0);
