// 웹의 지도 자료에서 app/assets/campus_map.json을 만든다. © OpenStreetMap contributors
// 웹의 건물이나 배경 자료가 바뀌면 다시 돌린다: node tool/gen_campus_map.mjs (app 폴더에서, Node 23 이상)
import { registerHooks } from "node:module";
import { readFileSync, writeFileSync } from "node:fs";

const web = new URL("../../web/", import.meta.url);
// 웹의 TypeScript를 그대로 읽는다. "@/" 경로, 확장자 없는 import, JSON import를 풀어 준다
registerHooks({
  resolve(spec, context, next) {
    if (spec.startsWith("@/")) spec = new URL(spec.slice(2), web).href;
    if (/^(\.|file:)/.test(spec) && !/\.(ts|json|mjs|js)$/.test(spec)) spec += ".ts";
    return next(spec, context);
  },
  load(url, context, next) {
    if (!url.endsWith(".json")) return next(url, context);
    return { format: "module", source: "export default " + readFileSync(new URL(url), "utf8"), shortCircuit: true };
  },
});

const { ROWS, shapeRow } = await import("@/lib/buildings");
const { shapeOf, heightOf } = await import("@/lib/map/project");
const { campusMarks } = await import("@/lib/map/data");
const readJson = (path) => JSON.parse(readFileSync(new URL(path, web), "utf8"));
const background = readJson("public/map/background.json");
const { paths } = readJson("public/map/paths.json");

// 지붕, 운동장 고르기의 계산은 웹의 scene.js에서 함수 글을 그대로 가져와 쓴다
const scene = readFileSync(new URL("lib/map/scene.js", web), "utf8");
const pick = (from, to) => scene.slice(scene.indexOf(from), scene.indexOf(to));
const THREE = {
  BufferGeometry: class { setAttribute(_, values) { this.values = values; } computeVertexNormals() {} addGroup() {} },
  Float32BufferAttribute: function (values) { return values; },
};
const { roofOf, within, span } = new Function("THREE",
  pick("// 점이 다각형 안에", "function ribbons") + "return { roofOf, within, span };")(THREE);

const round = (n) => Math.round(n * 10) / 10;
const points = (list) => list.map((p) => p.map(round));
// 지붕 삼각형을 [x, z, 높이] 세 점씩 묶는다
const faces = (values) => Array.from({ length: values.length / 9 }, (_, f) =>
  [0, 3, 6].map((i) => [values[f * 9 + i], values[f * 9 + i + 2], values[f * 9 + i + 1]].map(round)));

const buildings = ROWS.map((row) => {
  const shape = shapeOf(shapeRow(row));
  const blocks = shape.parts.length ? shape.parts : [{ footprint: shape.footprint, from: 0, to: heightOf(shape.floors) }];
  return {
    name: shape.name,
    no: shape.no,
    blocks: blocks.map((b) => ({
      footprint: points(b.footprint), from: round(b.from), to: round(b.to),
      roof: b.roof && b.roofHeight ? faces(roofOf(b.footprint, b.to, b.roofHeight, b.roof).values) : [],
    })),
  };
});

const field = background.areas.find((a) => a[2] === "운동장");
const out = {
  boundary: points(background.boundary),
  context: background.context.map(points),
  green: background.green.map(points),
  water: background.water.map(points),
  field: points(background.green.filter((g) => within(field, g)).sort((a, b) => span(a) - span(b))[0]),
  // 길의 폭(미터)은 scene.js의 ribbons가 쓰는 반폭의 두 배다
  roads: background.roads.map(([kind, p]) => ({ width: kind === 1 ? 4 : 2.6, points: points(p) })),
  // 교내 큰 길: 교지 안을 지나는 찻길(종류 2)
  lanes: background.roads.filter(([kind, p]) => kind === 2 && p.filter((q) => within(q, background.boundary)).length > p.length / 2).map(([, p]) => points(p)),
  walks: paths.filter(([kind]) => kind === 1).map(([, p]) => points(p)),
  steps: paths.filter(([kind]) => kind === 2).map(([, p]) => points(p)),
  marks: campusMarks(background).map((m) => ({ x: round(m.x), z: round(m.y), label: m.t, kind: m.k })),
  buildings,
};
writeFileSync(new URL("../assets/campus_map.json", import.meta.url), JSON.stringify(out) + "\n");
console.log(`건물 ${buildings.length}, 둘레 건물 ${out.context.length}, 길 ${out.roads.length}, 표시 ${out.marks.length}`);
