// 식당 화면과 지도 패널이 같이 쓰는 글자
import type { Cafeteria } from "./api";

export const cafeteriaPlace = (c: Cafeteria) => `${c.building} ${c.floor}`;
export const price = (won: string) => (/^\d+$/.test(won) ? `${Number(won).toLocaleString("ko-KR")}원` : won);
/** 날마다 바뀌는 식단 가운데 오늘부터의 것. 늘 파는 메뉴는 그대로다. today는 YYYY-MM-DD. */
export const upcomingMenus = (c: Cafeteria, today: string) => c.menus.filter((m) => m.date === null || m.date >= today);
