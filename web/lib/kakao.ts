import { SIGNED_OUT } from "./api";
import { searchMatcher } from "./searchText";

/** 카카오맵 JavaScript 키. 없으면 지도 자리를 보이지 않고 가게도 찾지 않는다 */
const KEY = process.env.NEXT_PUBLIC_KAKAO_MAP_KEY;
export const HAS_MAP = !!KEY;
export const SCHOOL = { latitude: 37.5503, longitude: 127.0739 };

// 쓰는 것만 적은 카카오맵 SDK의 모양. https://apis.map.kakao.com/web/documentation/
export type LatLng = object;
export type MapObject = { setCenter(at: LatLng): void; getLevel(): number; setLevel(level: number, options?: { animate: boolean }): void };
export type Overlay = { setMap(map: MapObject | null): void };
type Found = { id: string; place_name: string; road_address_name: string; address_name: string; x: string; y: string };
type SearchOptions = { location: LatLng; radius: number; sort: string; size: number; page: number };
export type Sdk = {
  load(done: () => void): void;
  LatLng: new (latitude: number, longitude: number) => LatLng;
  Map: new (el: HTMLElement, options: { center: LatLng; level: number }) => MapObject;
  CustomOverlay: new (options: { map: MapObject; position: LatLng; content: HTMLElement; yAnchor: number }) => Overlay;
  services: {
    Places: new () => { keywordSearch(query: string, done: (found: Found[], status: string, pages: { hasNextPage: boolean }) => void, options: SearchOptions): void };
    Status: { OK: string; ZERO_RESULT: string };
    SortBy: { ACCURACY: string };
  };
};

let loading: Promise<Sdk> | undefined;
/** SDK는 처음 쓸 때 한 번만 받는다 */
export const loadSdk = () => (loading ??= new Promise<Sdk>((done, fail) => {
  const script = document.createElement("script");
  script.src = `https://dapi.kakao.com/v2/maps/sdk.js?appkey=${KEY}&libraries=services&autoload=false`;
  script.onload = () => { const sdk = (window as unknown as { kakao: { maps: Sdk } }).kakao.maps; sdk.load(() => done(sdk)); };
  script.onerror = () => { loading = undefined; script.remove(); fail(new Error("지도를 불러오지 못했어요")); };
  document.head.append(script);
}));

/** 카카오맵이 준 가게. 약관 때문에 이 화면의 메모리에만 두고 서버, 주소, 브라우저 저장소, 기록에 남기지 않는다 */
export type Place = { id: string; name: string; address: string; latitude: number; longitude: number };
export type PlacePage = { places: Place[]; hasNext: boolean };
/** 우리가 저장하는 것. 이것으로 다시 찾는다 */
export type PlaceKey = { placeId: string; query: string };

// 고를 때와 다시 찾을 때 조건이 같아야 같은 결과에서 같은 가게가 나온다. 앱은 서버(KakaoLocalClient)로 찾으므로 그쪽과도 같아야 한다
const RADIUS = 3000, SIZE = 15, MAX_PAGES = 3;
// 서버가 목록을 거를 때 한 번에 받는 수(ShopController.MAX_PLACES)
const MAX_IDS = 100;
// 한꺼번에 많이 부르지 않게 차례를 기다린다
const AT_ONCE = 3;
let running = 0;
const waiting: (() => void)[] = [];
async function inTurn<T>(work: () => Promise<T>): Promise<T> {
  if (running >= AT_ONCE) await new Promise<void>((go) => waiting.push(go));
  else running++;
  try { return await work(); }
  finally { const next = waiting.shift(); if (next) next(); else running--; }
}

const search = (query: string, page: number) => inTurn(async () => {
  const sdk = await loadSdk(), { Places, Status, SortBy } = sdk.services;
  return new Promise<PlacePage>((done, fail) => new Places().keywordSearch(query, (found, status, pages) => {
    if (status === Status.ZERO_RESULT) return done({ places: [], hasNext: false });
    if (status !== Status.OK) return fail(new Error("카카오맵에서 찾지 못했어요"));
    done({ places: found.map((it) => ({ id: it.id, name: it.place_name, address: it.road_address_name || it.address_name, latitude: +it.y, longitude: +it.x })), hasNext: pages.hasNextPage });
  }, { location: new sdk.LatLng(SCHOOL.latitude, SCHOOL.longitude), radius: RADIUS, sort: SortBy.ACCURACY, size: SIZE, page }));
});

// 같은 학생이 화면을 열어 둔 동안 같은 검색을 거듭하지 않게 둔다. 새로 고치거나 로그아웃하면 사라진다
const pages = new Map<string, Promise<PlacePage>>(), known = new Map<string, Place>(), missing = new Set<string>();
/** 로그아웃하면 다른 학생이 이어서 쓰지 않게 지운다 */
export function clearPlaces(): void {
  pages.clear();
  known.clear();
  missing.clear();
}
if (typeof window !== "undefined") window.addEventListener(SIGNED_OUT, clearPlaces);

/** 학교 주변에서 가게를 찾는다. 한 쪽에 15곳이고 45곳까지 나온다 */
export function searchPlaces(query: string, page = 1): Promise<PlacePage> {
  const key = `${page} ${query}`, kept = pages.get(key);
  if (kept) return kept;
  const found = search(query, page);
  pages.set(key, found);
  found.then(({ places }) => places.forEach((it) => known.set(it.id, it)), () => pages.delete(key));
  return found;
}

const keyOf = ({ placeId, query }: PlaceKey) => `${placeId} ${query}`;
/** 이미 찾은 가게. 찾지 못했던 가게면 null, 아직 찾기 전이면 undefined다 */
export const knownPlace = (key: PlaceKey): Place | null | undefined => (HAS_MAP ? known.get(key.placeId) ?? (missing.has(keyOf(key)) ? null : undefined) : null);

/** 저장한 검색어로 다시 찾아 ID가 같은 가게를 준다. 없으면 null이다 */
export async function findPlace(key: PlaceKey): Promise<Place | null> {
  for (let page = 1; page <= MAX_PAGES; page++) {
    const { places, hasNext } = await searchPlaces(key.query, page), place = places.find((it) => it.id === key.placeId);
    if (place) return place;
    if (!hasNext) break;
  }
  missing.add(keyOf(key));
  return null;
}

// 지도가 답하지 않아도 목록은 보여야 한다
const PATIENCE = 6_000;
/** 친 말로 찾은 장소의 ID를 모두 준다. 카카오는 45곳까지만 주므로, 화면에 이미 이름이 보인 가게 가운데 맞는 것도 더한다 */
export async function findPlaceIds(query: string): Promise<string[]> {
  const search = async () => {
    const ids: string[] = [];
    for (let page = 1; page <= MAX_PAGES; page++) {
      const { places, hasNext } = await searchPlaces(query, page);
      ids.push(...places.map((it) => it.id));
      if (!hasNext) break;
    }
    return ids;
  };
  const late = new Promise<never>((_, fail) => setTimeout(() => fail(new Error("카카오맵이 답하지 않아요")), PATIENCE));
  const found = await Promise.race([search(), late]), matches = searchMatcher(query), shown = [...known.values()].filter((it) => matches(it.name)).map((it) => it.id);
  return [...new Set([...found, ...shown])].slice(0, MAX_IDS);
}
