import { CAMPUS_CENTER } from "./sun";

/** 번호가 없는 건물의 동그라미에 번호 대신 넣는 건물 아이콘(viewBox 0 0 24 24, 선) */
export const BUILDING_ICON = "M5 21V4h14v17M3 21h18M9 8.5h.01M15 8.5h.01M9 13h.01M15 13h.01M12 21v-4";
const M_PER_DEG = 111_320, COS = Math.cos((CAMPUS_CENTER.lat * Math.PI) / 180);
export const FLOOR_HEIGHT_M = 3.6, HEIGHT_SCALE = 1.25, DEFAULT_FLOORS = 4;

/** 경도·위도를 캠퍼스 가운데 기준 미터로 바꾼다. 동쪽이 +x, 북쪽이 -y(화면에서 위). */
export const project = ([lon, lat]: readonly [number, number]): [number, number] =>
  [(lon - CAMPUS_CENTER.lon) * COS * M_PER_DEG, -(lat - CAMPUS_CENTER.lat) * M_PER_DEG];
export const unproject = ([x, y]: readonly [number, number]): [number, number] =>
  [CAMPUS_CENTER.lon + x / (COS * M_PER_DEG), CAMPUS_CENTER.lat - y / M_PER_DEG];
type Point = [number, number];
const isPoint = (p: unknown): p is Point => Array.isArray(p) && p.length === 2 && p.every((n) => typeof n === "number" && Number.isFinite(n));
export const MAX_BASE_M = 60, MAX_PART_M = 200, MAX_ROOF_M = 40;
const ROOFS = ["pyramid", "gable", "hip"] as const;
/**
 * 서버가 준 건물 하나를 지도가 그릴 모양으로 바꾼다. 밖에서 온 자료라 모양을 확인한다.
 * 바닥 윤곽이 잘못됐으면 null, 땅 높이가 이상하면 0, 잘못된 부분은 그 부분만 뺀다.
 */
export function shapeOf(b: { name?: unknown; floors?: unknown; no?: unknown; polygon?: unknown; base?: unknown; parts?: unknown }) {
  if (!Array.isArray(b.polygon) || b.polygon.length < 3 || !b.polygon.every(isPoint)) return null;
  const base = typeof b.base === "number" && Number.isFinite(b.base) ? Math.min(MAX_BASE_M, Math.max(0, b.base)) : 0;
  const parts = (Array.isArray(b.parts) ? b.parts : []).flatMap((p: { polygon?: unknown; from?: unknown; to?: unknown; roof?: unknown; roofHeight?: unknown } | null) => {
    if (!p || !Array.isArray(p.polygon) || p.polygon.length < 3 || !p.polygon.every(isPoint)) return [];
    const { from, to } = p;
    if (typeof from !== "number" || typeof to !== "number" || !(from >= 0) || !(to > from) || to > MAX_PART_M) return [];
    // 지붕은 아는 모양이고 높이가 맞을 때만 그린다. 아니면 평지붕이다
    const roof = ROOFS.find((r) => r === p.roof), roofHeight = typeof p.roofHeight === "number" && p.roofHeight > 0 && p.roofHeight <= MAX_ROOF_M ? p.roofHeight : 0;
    return [{ footprint: (p.polygon as Point[]).map(project), from, to, ...(roof && roofHeight ? { roof, roofHeight } : {}) }];
  });
  return {
    name: typeof b.name === "string" ? b.name : "", floors: typeof b.floors === "number" ? b.floors : null, no: typeof b.no === "number" ? b.no : null,
    footprint: (b.polygon as Point[]).map(project), base, parts,
  };
}
/** 층수를 모르면 4층으로 본다. */
export const heightOf = (floors: number | null) => (floors && floors > 0 ? floors : DEFAULT_FLOORS) * FLOOR_HEIGHT_M * HEIGHT_SCALE;
