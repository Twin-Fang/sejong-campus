// 걸어가는 길 찾기. 길 그물은 보행로·찻길·계단의 점들을 좌표가 같은 것끼리 이어 붙인 것이다.
export type Point = [number, number];
export type PathRow = [kind: number, points: Point[]]; // kind 0 찻길·골목, 1 보행로, 2 계단
export type RoadNet = { points: Point[]; links: [to: number, meters: number, stairs: boolean][][] };
export type Route = { points: Point[]; meters: number; minutes: number; stairs: boolean };

const WALK_M_PER_MIN = 75; // 시속 4.5km
const REACH_M = 60;        // 건물 둘레에서 이보다 먼 길밖에 없으면 닿지 않는 것으로 본다
const SLACK_M = 15;        // 가장 가까운 길보다 이만큼 더 먼 길까지는 도착점 후보로 본다

export function buildNet(paths: readonly PathRow[]): RoadNet {
  const ids = new Map<string, number>(), points: Point[] = [], links: RoadNet["links"] = [];
  const node = (p: Point) => {
    const key = `${p[0]},${p[1]}`;
    let id = ids.get(key);
    if (id === undefined) { id = points.length; ids.set(key, id); points.push(p); links.push([]); }
    return id;
  };
  for (const [kind, pts] of paths) {
    for (let i = 0; i < pts.length - 1; i++) {
      const a = node(pts[i]), b = node(pts[i + 1]);
      if (a === b) continue;
      const d = Math.hypot(points[a][0] - points[b][0], points[a][1] - points[b][1]);
      links[a].push([b, d, kind === 2]); links[b].push([a, d, kind === 2]);
    }
  }
  return { points, links };
}

function toSegment(p: Point, a: Point, b: Point): number {
  const dx = b[0] - a[0], dy = b[1] - a[1];
  const t = Math.max(0, Math.min(1, ((p[0] - a[0]) * dx + (p[1] - a[1]) * dy) / (dx * dx + dy * dy || 1)));
  return Math.hypot(p[0] - a[0] - t * dx, p[1] - a[1] - t * dy);
}
const toOutline = (p: Point, poly: readonly Point[]) => poly.reduce((min, a, i) => Math.min(min, toSegment(p, a, poly[(i + 1) % poly.length])), Infinity);

/** from에서 건물(바닥 모양)까지 가장 짧게 걷는 길. 길이 닿지 않으면 null. */
export function findRoute(net: RoadNet, from: Point, footprint: readonly Point[]): Route | null {
  const n = net.points.length, dist = new Array<number>(n).fill(Infinity), prev = new Array<number>(n).fill(-1), done = new Array<boolean>(n).fill(false);
  let start = -1, best = Infinity;
  net.points.forEach((p, i) => { const d = Math.hypot(p[0] - from[0], p[1] - from[1]); if (d < best) { best = d; start = i; } });
  if (start < 0) return null;
  dist[start] = best;
  // ponytail: 점 1천 개라 단순 탐색(점 수의 제곱)으로 충분하다. 길 자료가 수만 점으로 커지면 우선순위 큐로 바꾼다.
  for (;;) {
    let u = -1;
    for (let i = 0; i < n; i++) if (!done[i] && dist[i] < Infinity && (u < 0 || dist[i] < dist[u])) u = i;
    if (u < 0) break;
    done[u] = true;
    for (const [to, d] of net.links[u]) if (dist[u] + d < dist[to]) { dist[to] = dist[u] + d; prev[to] = u; }
  }
  // 건물 둘레에서 가장 가까운 길과, 그보다 15m 안에서 더 먼 길들 가운데 걷는 거리가 가장 짧은 점에서 끝낸다
  const gap = net.points.map((p, i) => (dist[i] < Infinity ? toOutline(p, footprint) : Infinity)), near = Math.min(...gap);
  if (near > REACH_M) return null;
  let end = -1, meters = Infinity;
  gap.forEach((g, i) => { if (g <= near + SLACK_M && dist[i] + g < meters) { meters = dist[i] + g; end = i; } });
  const points: Point[] = [];
  let stairs = false;
  for (let i = end; i >= 0; i = prev[i]) {
    points.unshift(net.points[i]);
    if (prev[i] >= 0 && net.links[i].some(([to, , isStairs]) => to === prev[i] && isStairs)) stairs = true;
  }
  points.unshift(from);
  return { points, meters, minutes: Math.max(1, Math.ceil(meters / WALK_M_PER_MIN)), stairs };
}

/** "걸어서 약 5분 · 310m · 계단 있음". 거리는 10m 단위로 반올림한다. */
export function routeLabel(r: Route): string {
  return `걸어서 약 ${r.minutes}분 · ${Math.round(r.meters / 10) * 10}m${r.stairs ? " · 계단 있음" : ""}`;
}
