// 지도 배경 자료. © OpenStreetMap contributors (ODbL). public/map/에 받아 둔 파일을 한 번만 읽는다.
import type { PathRow, Point } from "./route";

export type Background = { boundary: Point[]; context: Point[][]; green: Point[][]; water: Point[][]; roads: PathRow[]; areas: [x: number, y: number, name: string][] };

async function read<T>(url: string, check: (data: unknown) => data is T): Promise<T> {
  const res = await fetch(url);
  if (!res.ok) throw new Error(`${url} 응답 ${res.status}`);
  const data: unknown = await res.json();
  if (!check(data)) throw new Error(`${url} 형식이 달라요`);
  return data;
}
const has = (data: unknown, key: string) => typeof data === "object" && data !== null && Array.isArray((data as Record<string, unknown>)[key]);

let background: Promise<Background> | undefined, paths: Promise<PathRow[]> | undefined;
export const loadBackground = () => (background ??= read("/map/background.json", (d): d is Background => ["boundary", "context", "green", "water", "roads", "areas"].every((k) => has(d, k))));
export const loadPaths = () => (paths ??= read("/map/paths.json", (d): d is { paths: PathRow[] } => has(d, "paths")).then((d) => d.paths));

export type Mark = { x: number; y: number; t: string; k: "station" | "gate" | "place" };
/**
 * 길잡이 표시. 역은 지도 자료에서 읽는다.
 * 정문·후문은 OpenStreetMap에 이름 붙은 자료가 없어, 캠퍼스를 지나는 길이 경계와 만나는 두 점에 이름을 붙였다(미확인).
 */
export function campusMarks(bg: Background): Mark[] {
  const station = bg.areas.find((a) => a[2] === "어린이대공원역");
  const field = bg.areas.find((a) => a[2] === "운동장");
  return [...(station ? [{ x: station[0], y: station[1], t: "어린이대공원역", k: "station" as const }] : []), { x: 111, y: 105, t: "정문", k: "gate" }, { x: -109, y: -315, t: "후문", k: "gate" }, ...(field ? [{ x: field[0], y: field[1], t: "운동장", k: "place" as const }] : [])];
}
