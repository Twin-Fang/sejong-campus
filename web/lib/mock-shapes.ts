import type { BuildingPart } from "./api";
import { unproject } from "./map/project";

// 교내 건물의 덩어리(저층부, 고층부, 탑, 지붕). 운영에서는 서버가 건물 자료에 실어 준다.
// 윤곽은 OpenStreetMap 건물 윤곽을 바탕으로 학교 캠퍼스 맵 그림과 사진에 맞춰 나눴다. © OpenStreetMap contributors
// 높이(미터)는 층수(한 층 4.5m)와 그림을 보고 어림한 값이다(미확인). 근거는 docs/reference/sejong-building-shapes.md
type Pt = [number, number];
const F = 4.5;
const part = (polygon: Pt[], from: number, to: number, roof?: BuildingPart["roof"], roofHeight?: number): BuildingPart =>
  ({ polygon: polygon.map(unproject), from, to, ...(roof ? { roof, roofHeight } : {}) });

/** 윤곽을 가장 긴 변에 맞춘 직사각형으로 보고, 그 안의 자리를 비율로 가리킨다. s는 긴 쪽(1이 북쪽, 동서로 누웠으면 서쪽), t는 짧은 쪽(1이 서쪽, 없으면 북쪽). */
function frame(f: Pt[]) {
  let u: Pt = [1, 0], best = 0;
  f.forEach((q, i) => { const r = f[(i + 1) % f.length], l = Math.hypot(r[0] - q[0], r[1] - q[1]); if (l > best) { best = l; u = [(r[0] - q[0]) / l, (r[1] - q[1]) / l]; } });
  if (u[1] > .05 || (Math.abs(u[1]) <= .05 && u[0] > 0)) u = [-u[0], -u[1]];
  let v: Pt = [-u[1], u[0]];
  if (v[0] > .05 || (Math.abs(v[0]) <= .05 && v[1] > 0)) v = [-v[0], -v[1]];
  const su = f.map((q) => q[0] * u[0] + q[1] * u[1]), sv = f.map((q) => q[0] * v[0] + q[1] * v[1]);
  const u0 = Math.min(...su), ul = Math.max(...su) - u0, v0 = Math.min(...sv), vl = Math.max(...sv) - v0;
  const at = (s: number, t: number): Pt => { const a = u0 + s * ul, b = v0 + t * vl; return [u[0] * a + v[0] * b, u[1] * a + v[1] * b]; };
  return {
    rect: (s0: number, s1: number, t0: number, t1: number): Pt[] => [at(s0, t0), at(s1, t0), at(s1, t1), at(s0, t1)],
    disc: (s: number, t: number, r: number): Pt[] => { const [x, y] = at(s, t); return Array.from({ length: 12 }, (_, i): Pt => [x + r * Math.cos(i * Math.PI / 6), y + r * Math.sin(i * Math.PI / 6)]); },
  };
}
/** 윤곽을 가운데 기준으로 k배 한다 */
const grow = (f: Pt[], k: number): Pt[] => { const cx = f.reduce((t, q) => t + q[0], 0) / f.length, cy = f.reduce((t, q) => t + q[1], 0) / f.length; return f.map(([x, y]): Pt => [cx + (x - cx) * k, cy + (y - cy) * k]); };

export const SHAPES: Record<string, (f: Pt[]) => BuildingPart[]> = {
  // 뒤(서쪽)로 갈수록 높아지는 계단식
  집현관: (f) => [part(f, 0, 6 * F), part(frame(f).rect(0, 1, .5, 1), 6 * F, 10 * F)],
  // 큰 객석 덩어리 위로 무대 탑이 올라오고, 정문 쪽(북쪽) 앞에 흰 기둥이 줄지어 선다
  대양홀: (f) => { const r = frame(f).rect; return [
    part(f, 0, 18), part(grow(f, .5), 18, 26), part(r(.2, .8, .97, 1.1), 14, 18),
    ...[.24, .34, .44, .56, .66, .76].map((s) => part(r(s - .012, s + .012, 1.06, 1.09), 0, 14)),
  ]; },
  군자관: (f) => [part(f, 0, 6 * F), part(frame(f).rect(.4, .6, .55, .9), 6 * F, 6 * F + 3)],
  // 높은 동 두 개. 남쪽 동이 조금 더 높고 옥상에 헬기장이 있다
  광개토관: () => [
    part([[-2, 9], [-20, 26], [-54, -9], [-36, -26]], 0, 15 * F), part([[-12, 2], [-22, 12], [-44, -11], [-34, -20]], 15 * F, 15 * F + 4),
    part([[-54, -9], [-71, -27], [-29, -67], [-12, -50]], 0, 13 * F),
  ],
  진관홀: (f) => [part(f, 0, 6 * F, "hip", 4)],
  용덕관: (f) => [part(f, 0, 5 * F), part(frame(f).rect(.5, 1, .1, .9), 5 * F, 6 * F + 1)],
  홍진구조실험센터: (f) => [part(f, 0, 2 * F)],
  "별관 평생교육원": (f) => [part(f, 0, 3 * F)],
  // 북쪽 무리에서 가장 높고 파란 경사 지붕이다
  충무관: (f) => [part(f, 0, 9 * F, "gable", 4)],
  율곡관: (f) => [part(f, 0, 6 * F, "gable", 3.5)],
  다산관: (f) => [part(f, 0, 5 * F)],
  // 층마다 트인 주차 건물, 북서쪽 끝에 둥근 유리 탑
  주차빌딩: (f) => [part(f, 0, 4 * F), part(frame(f).disc(.97, .5, 8), 0, 4 * F + 6)],
  "동천관 학술정보원": (f) => [part(f, 0, 10 * F), part(grow(f, .4), 10 * F, 10 * F + 4)],
  우정당: (f) => [part(f, 0, 2 * F)],
  // 돌 기단, 붉은 벽돌 몸체, 두 겹 지붕
  박물관: (f) => { const r = frame(f).rect; return [
    part(r(0, 1, 0, 1), 0, 5), part(r(.08, .92, .12, .88), 5, 12), part(r(0, 1, 0, 1), 12, 12.5, "hip", 3.5),
    part(r(.22, .78, .3, .7), 12.5, 17), part(r(.12, .88, .15, .85), 17, 17.5, "hip", 4.5),
  ]; },
  애지헌: (f) => [part(f, 0, 8, "gable", 6)],
  // 시계탑: 민벽 몸통, 난간, 아치 종루, 시계 층, 사각뿔 지붕
  대양타워: (f) => [part(f, 0, 32), part(grow(f, 1.14), 32, 33), part(grow(f, .86), 33, 38), part(f, 38, 42, "pyramid", 8)],
  // 낮고 넓은 저층부 위에 동쪽에서 물러난 고층부
  대양AI센터: (f) => { const r = frame(f).rect; return [part(f, 0, 3 * F), part(r(.08, .92, .28, .95), 3 * F, 12 * F), part(r(.4, .6, .5, .75), 12 * F, 12 * F + 3)]; },
  세종관: (f) => { const r = frame(f).rect; return [part(r(0, .55, 0, 1), 0, 3 * F), part(r(.55, 1, 0, 1), 0, 2 * F)]; },
  // 큰길 쪽 유리 몸통 가운데에 갈색 덩어리가 솟는다. 꺾인 윤곽은 위에서 본 사진이 없어 아직 못 그렸다
  학생회관: (f) => { const r = frame(f).rect; return [part(f, 0, 5 * F), part(r(.42, .58, 0, 1), 5 * F, 5 * F + 3.5), part(r(.1, .3, .25, .8), 5 * F, 5 * F + 2.5), part(r(.68, .88, .25, .8), 5 * F, 5 * F + 2.5)]; },
};

// 정문: 붉은 기둥 위에 기와지붕을 얹은 단층 문(창경궁 명정문 양식). 자리와 크기는 그림으로 어림했다(미확인)
const GATE_AT: Pt = [111, 105], GATE_U: Pt = [.41, -.91], GATE_V: Pt = [.91, .41];
const gateRect = (s0: number, s1: number, t0: number, t1: number): Pt[] =>
  ([[s0, t0], [s1, t0], [s1, t1], [s0, t1]] as Pt[]).map(([s, t]): Pt => [GATE_AT[0] + GATE_U[0] * s + GATE_V[0] * t, GATE_AT[1] + GATE_U[1] * s + GATE_V[1] * t]);
export const GATE = { key: "정문", name: "", floors: 1, footprint: gateRect(-9, 9, -3.5, 3.5) };
SHAPES.정문 = () => [
  ...[-7.5, -2.5, 2.5, 7.5].flatMap((s) => [-2.6, 2.6].map((t) => part(gateRect(s - .45, s + .45, t - .45, t + .45), 0, 5.5))),
  part(gateRect(-8.2, 8.2, -3.2, 3.2), 5.5, 6.3), part(gateRect(-11, 11, -5.5, 5.5), 6.3, 6.8, "hip", 4),
];
