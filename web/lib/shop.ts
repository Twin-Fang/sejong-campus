import type { IconName } from "@/components/Icon";
import type { Shop, ShopDeal, ShopKind, ShopMood, ShopReportReason } from "./api";
import { pastDateLabel } from "./notice";

export const NEARBY = "/nearby";
export const KINDS: { value: ShopKind; label: string; icon: IconName }[] = [
  { value: "MEAL", label: "밥집", icon: "meal" }, { value: "CAFE", label: "카페", icon: "cup" }, { value: "BAR", label: "술집", icon: "beer" }, { value: "ETC", label: "그 밖", icon: "bag" },
];
export const kindOf = (kind: ShopKind) => KINDS.find((it) => it.value === kind)!;
export const MOODS: { value: ShopMood; label: string }[] = [{ value: "ALONE", label: "혼밥" }, { value: "GROUP", label: "과모임" }, { value: "LATE_NIGHT", label: "늦은 밤" }, { value: "STUDY", label: "공부하기" }];
export const moodLabel = (mood: ShopMood) => MOODS.find((it) => it.value === mood)!.label;
export const SHOP_REASONS: { value: ShopReportReason; label: string }[] = [
  { value: "WRONG_INFO", label: "이름이나 위치, 시간이 달라요" }, { value: "CLOSED", label: "문을 닫은 가게예요" }, { value: "DEAL_CHANGED", label: "제휴 내용이 달라요" }, { value: "OTHER", label: "다른 이유가 있어요" },
];

const hour = (time: string) => time.slice(0, 5);
/** "11:00 ~ 21:00", "24시간" */
export const hoursOf = ({ opensAt, closesAt }: Shop) => (!opensAt || !closesAt ? "" : opensAt === closesAt ? "24시간" : `${hour(opensAt)} ~ ${hour(closesAt)}`);
/** "지금 열었어요", "11:00에 열어요". 시각을 모르면 빈 글이다 */
export const openText = ({ open, opensAt }: Shop) => (open === null || !opensAt ? "" : open ? "지금 열었어요" : `${hour(opensAt)}에 열어요`);
/** 길 찾기는 카카오맵으로 넘긴다. 위치를 모르는 가게는 이름과 있는 곳으로 찾는다 */
export const wayUrl = ({ name, address, latitude, longitude }: Shop) => (latitude === null ? `https://map.kakao.com/link/search/${encodeURIComponent(`${name} ${address}`)}` : `https://map.kakao.com/link/to/${encodeURIComponent(name.replaceAll(",", " "))},${latitude},${longitude}`);
export const endsLabel = (endsOn: string) => `${pastDateLabel(endsOn)}까지`;
export const HOW = "매장에서 학생증이나 모바일 학생증을 보여 주세요.";

export type Pin = { id: string; name: string; kind: ShopKind; latitude: number; longitude: number; deal: boolean };
/** 위치를 아는 가게만 지도에 보인다 */
export const pinsOf = (shops: Shop[]): Pin[] => shops.flatMap(({ id, name, kind, latitude, longitude, deal }) => (latitude === null || longitude === null ? [] : [{ id, name, kind, latitude, longitude, deal: deal !== null }]));
export const isBar = ({ shop }: ShopDeal) => shop?.kind === "BAR";
