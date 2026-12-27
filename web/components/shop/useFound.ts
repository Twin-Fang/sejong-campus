import { useCallback } from "react";
import type { ShopFilter } from "@/lib/api";
import { HAS_MAP, findPlaceIds } from "@/lib/kakao";
import { useLoad } from "@/lib/useLoad";

type Found = Required<Pick<ShopFilter, "query" | "placeIds">> & { /** 카카오맵이 답하지 않아 저장한 검색어로만 찾는지 */ onlySaved: boolean };
const NOTHING: Found = { query: "", placeIds: [], onlySaved: false };

/** 목록에서 가게를 이름으로 찾을 때, 친 말로 카카오맵에서 찾은 장소의 ID를 준다. 찾는 동안은 undefined다 */
export function useFound(query: string): Found | undefined {
  const { value } = useLoad(useCallback(async (): Promise<Found> => {
    if (!query) return NOTHING;
    try { return { query, placeIds: HAS_MAP ? await findPlaceIds(query) : [], onlySaved: !HAS_MAP }; }
    catch { return { query, placeIds: [], onlySaved: true }; }
  }, [query]));
  return !query ? NOTHING : value?.query === query ? value : undefined;
}
