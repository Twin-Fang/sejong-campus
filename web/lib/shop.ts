import type { IconName } from "@/components/Icon";
import type { Shop, ShopDeal, ShopKind, ShopMood, ShopReportReason } from "./api";
import type { Place, PlaceKey } from "./kakao";
import { pastDateLabel } from "./notice";

export const NEARBY = "/nearby";
export const REQUESTS = `${NEARBY}/requests`;
/** 제휴 매장을 맛집으로 등록해 달라고 요청하는 화면 */
export const requestUrl = (shopId: string) => `${NEARBY}/new?shop=${shopId}&as=request`;
export const KINDS: { value: ShopKind; label: string; icon: IconName }[] = [
  { value: "MEAL", label: "밥집", icon: "meal" }, { value: "CAFE", label: "카페", icon: "cup" }, { value: "BAR", label: "술집", icon: "beer" }, { value: "ETC", label: "그 밖", icon: "bag" },
];
export const kindOf = (kind: ShopKind) => KINDS.find((it) => it.value === kind)!;
export const MOODS: { value: ShopMood; label: string }[] = [{ value: "ALONE", label: "혼밥" }, { value: "GROUP", label: "과모임" }, { value: "LATE_NIGHT", label: "늦은 밤" }, { value: "STUDY", label: "공부하기" }];
export const moodLabel = (mood: ShopMood) => MOODS.find((it) => it.value === mood)!.label;
export const SHOP_REASONS: { value: ShopReportReason; label: string }[] = [
  { value: "WRONG_INFO", label: "다른 가게가 나오거나 종류가 달라요" }, { value: "CLOSED", label: "문을 닫은 가게예요" }, { value: "DEAL_CHANGED", label: "제휴 내용이 달라요" }, { value: "OTHER", label: "다른 이유가 있어요" },
];

/** 길 찾기는 카카오맵으로 넘긴다. 장소 ID만 넣어 이름과 좌표를 주소에 남기지 않는다 */
export const wayUrl = (placeId: string) => `https://map.kakao.com/link/to/${placeId}`;
export const endsLabel = (endsOn: string) => `${pastDateLabel(endsOn)}까지`;
export const HOW = "매장에서 학생증이나 모바일 학생증을 보여 주세요.";
/** 추천받는 시간: "5시간 남았어요", "25분 남았어요" */
export function leftLabel(expiresAt: string, now = Date.now()): string {
  const minutes = Math.ceil((Date.parse(expiresAt) - now) / 60_000);
  return minutes <= 0 ? "끝났어요" : minutes < 60 ? `${minutes}분 남았어요` : `${Math.floor(minutes / 60)}시간 남았어요`;
}

export type Pin = { name: string; kind: ShopKind; latitude: number; longitude: number; deal: boolean };
/** 고른 가게만 지도에 찍는다. 불러오는 동안이나 찾지 못한 가게는 핀이 없다 */
export const pinOf = (shop: Pick<Shop, "kind" | "deal">, place: Place | null | undefined): Pin | null => (place ? { name: place.name, kind: shop.kind, latitude: place.latitude, longitude: place.longitude, deal: shop.deal !== null } : null);
export const isBar = ({ shop }: ShopDeal) => shop?.kind === "BAR";

/** 적는 화면에서 고른 가게. 카카오가 준 이름은 들고 다니지 않고 보일 때 다시 불러온다. fixed면 이미 있는 가게라 종류를 바꾸지 않는다 */
export type Picked = PlaceKey & { kind: ShopKind | null; areaId: string | null; fixed: boolean };
export const picked = ({ placeId, query, kind, areaId }: Shop, fixed = true): Picked => ({ placeId, query, kind, areaId, fixed });
export const placeInput = ({ placeId, query, kind, areaId }: Picked) => ({ placeId, query, kind: kind!, areaId });
