// 캠퍼스 지도를 Three.js로 세운다. 시안의 map3d-m9.js(관심 지도)와 map3d-v27.js(홈)를 옮긴 것이다.
// 좌표는 캠퍼스 가운데 기준 미터(동쪽 +x, 북쪽 -y)이고 배경 자료는 © OpenStreetMap contributors.
// mode "hero": 홈 히어로. 조작 없이 마우스를 따라 살짝 돌고, 건물에 올리면 이름이 뜬다.
// mode "explore": 관심 지도. 끌어서 옮기기, 확대, 돌리기, 건물 고르기, 길잡이 표시, 가는 길.
import * as THREE from "three";
import { BUILDING_ICON, heightOf } from "./project";
import { isDark } from "../theme";
import { daySun } from "./sun";

// TURN: 처음 시점. 정문(동쪽 111m, 남쪽 105m)에서 캠퍼스 가운데를 바라보는 방향에서 시계 방향으로 12도 더 돌렸다. 정문 앞길이 화면에 가로로 놓인다
const RAD = Math.PI / 180, EL = 32 * RAD, TURN = -Math.atan2(111, 105) - 12 * RAD;
// 색은 화면 토큰에서 읽는다. 밝게·어둡게가 바뀌면 다시 읽는다.
const TOK = { land: "bg-neutral-weak", green: "palette-green-100", water: "palette-blue-200", road: "palette-gray-400", body: "bg-layer-default", edge: "fg-neutral", live: "fg-brand", walk: "palette-gray-500", steps: "palette-gray-700", field: "palette-green-300", lane: "palette-gray-600" };

// 창문 무늬: 가로 8칸 × 세로 8층 가운데 절반쯤만 불이 켜진다. 벽 좌표가 미터라 4m × 4.5m마다 창 하나가 된다.
function windows() {
  const c = document.createElement("canvas"), g = c.getContext("2d"); c.width = c.height = 128;
  g.fillStyle = "black"; g.fillRect(0, 0, 128, 128); g.fillStyle = "white";
  let seed = 7; const rnd = () => (seed = seed * 16807 % 2147483647) / 2147483647;
  for (let y = 0; y < 8; y++) for (let x = 0; x < 8; x++) { if (rnd() > .55) continue; g.globalAlpha = .45 + rnd() * .55; g.fillRect(x * 16 + 4, y * 16 + 4, 8, 8); }
  const t = new THREE.CanvasTexture(c); t.wrapS = t.wrapT = THREE.RepeatWrapping; t.repeat.set(1 / 32, 1 / 36); t.colorSpace = THREE.SRGBColorSpace; return t;
}
function halo(solidTo) {
  const c = document.createElement("canvas"), g = c.getContext("2d"); c.width = c.height = 128;
  const r = g.createRadialGradient(64, 64, 0, 64, 64, 64); r.addColorStop(0, "white"); if (solidTo) r.addColorStop(solidTo, "white"); r.addColorStop(1, "transparent");
  g.fillStyle = r; g.fillRect(0, 0, 128, 128); return new THREE.CanvasTexture(c);
}
function shape(poly) { const s = new THREE.Shape(); poly.forEach((p, i) => (i ? s.lineTo(p[0], -p[1]) : s.moveTo(p[0], -p[1]))); return s; }
function flat(polys) { const g = new THREE.ShapeGeometry(polys.map(shape)); g.rotateX(-90 * RAD); return g; }
function solid(polys, h) { const g = new THREE.ExtrudeGeometry(polys.map(shape), { depth: h, bevelEnabled: false }); g.rotateX(-90 * RAD); return g; }
// 점이 다각형 안에 있는지
function within([x, y], poly) {
  let c = false;
  for (let i = 0, j = poly.length - 1; i < poly.length; j = i++) { const a = poly[i], b = poly[j]; if ((a[1] > y) !== (b[1] > y) && x < (b[0] - a[0]) * (y - a[1]) / (b[1] - a[1]) + a[0]) c = !c; }
  return c;
}
const span = poly => (Math.max(...poly.map(p => p[0])) - Math.min(...poly.map(p => p[0]))) * (Math.max(...poly.map(p => p[1])) - Math.min(...poly.map(p => p[1])));
/**
 * 지붕. 윤곽 위(y0)에서 h만큼 솟는다.
 * pyramid: 윤곽 가운데로 모이는 뿔. gable: 긴 쪽으로 용마루가 놓인 박공. hip: 용마루가 양 끝에서 물러난 우진각(전통 지붕도 이것으로 그린다).
 * gable과 hip은 윤곽을 가장 긴 변에 맞춘 직사각형으로 보고 덮는다.
 */
function roofOf(poly, y0, h, kind) {
  const tri = [];
  // 면이 위나 바깥을 보게 꼭짓점 순서를 맞춘다
  const face = (a, b, c) => { const n = (b[2] - a[2]) * (c[0] - a[0]) - (b[0] - a[0]) * (c[2] - a[2]); tri.push(...(n >= 0 ? [a, b, c] : [a, c, b])); };
  if (kind === "pyramid") {
    const cx = poly.reduce((t, q) => t + q[0], 0) / poly.length, cz = poly.reduce((t, q) => t + q[1], 0) / poly.length;
    poly.forEach((q, i) => { const r = poly[(i + 1) % poly.length]; face([q[0], y0, q[1]], [r[0], y0, r[1]], [cx, y0 + h, cz]); });
  } else {
    let u = [1, 0], best = 0;
    poly.forEach((q, i) => { const r = poly[(i + 1) % poly.length], l = Math.hypot(r[0] - q[0], r[1] - q[1]); if (l > best) { best = l; u = [(r[0] - q[0]) / l, (r[1] - q[1]) / l]; } });
    const v = [-u[1], u[0]], su = poly.map(q => q[0] * u[0] + q[1] * u[1]), sv = poly.map(q => q[0] * v[0] + q[1] * v[1]);
    let u0 = Math.min(...su), u1 = Math.max(...su), v0 = Math.min(...sv), v1 = Math.max(...sv);
    // 용마루는 늘 긴 쪽으로 놓는다
    let a = u, b2 = v; if (v1 - v0 > u1 - u0) { a = v; b2 = u; [u0, u1, v0, v1] = [v0, v1, u0, u1]; }
    const at = (s, w, y) => [a[0] * s + b2[0] * w, y, a[1] * s + b2[1] * w], mid = (v0 + v1) / 2, inset = kind === "hip" ? Math.min((v1 - v0) / 2, (u1 - u0) / 2) : 0;
    const A = at(u0, v0, y0), B = at(u1, v0, y0), C = at(u1, v1, y0), D = at(u0, v1, y0), R0 = at(u0 + inset, mid, y0 + h), R1 = at(u1 - inset, mid, y0 + h);
    face(A, B, R1); face(A, R1, R0); face(C, D, R0); face(C, R0, R1); face(D, A, R0); face(B, C, R1);
  }
  const g = new THREE.BufferGeometry(); g.setAttribute("position", new THREE.Float32BufferAttribute(tri.flat(), 3)); g.computeVertexNormals();
  g.addGroup(0, tri.length, 0); // 밤에는 [벽, 창문] 두 재질로 칠한다. 지붕은 창문이 없는 쪽을 쓴다
  return g;
}
function ribbons(roads, width) {
  const v = [];
  roads.forEach(([k, pts]) => {
    const w = width || (k === 1 ? 2 : 1.3);
    for (let i = 0; i < pts.length - 1; i++) {
      const [ax, az] = pts[i], [bx, bz] = pts[i + 1], dx = bx - ax, dz = bz - az, l = Math.hypot(dx, dz) || 1, nx = -dz / l * w, nz = dx / l * w;
      v.push(ax + nx, 0, az + nz, bx + nx, 0, bz + nz, bx - nx, 0, bz - nz, ax + nx, 0, az + nz, bx - nx, 0, bz - nz, ax - nx, 0, az - nz);
    }
  });
  const g = new THREE.BufferGeometry(); g.setAttribute("position", new THREE.Float32BufferAttribute(v, 3)); return g;
}

/**
 * @param {HTMLElement} el 지도가 들어갈 칸. 크기는 CSS가 정한다.
 * @param {object} o
 * @param {{boundary: number[][], context: number[][][], green: number[][][], water: number[][][], roads: [number, number[][]][]}} o.background
 * @param {[number, number[][]][]} [o.paths] 보행로(1)와 계단(2)
 * @param {{name: string, floors: number | null, footprint: number[][], base?: number, parts?: {footprint: number[][], from: number, to: number, roof?: string, roofHeight?: number}[]}[]} o.buildings base는 건물이 놓인 땅 높이(미터). parts가 있으면 그 덩어리들이 건물이고(저층부, 고층부, 탑), 없으면 바닥 윤곽을 층수만큼 세운다
 * @param {{x: number, y: number, t: string, k: string}[]} [o.marks] 길잡이 표시(역, 문)
 * @param {"hero" | "explore"} [o.mode]
 * @param {Date} o.time 해 위치를 정할 시각. 들어올 때 한 번만 정한다.
 * @param {number} [o.fitW] hero에서 지도가 차지할 폭의 비
 * @param {number} [o.fitH] hero에서 지도가 차지할 높이의 비
 * @param {Element | null} [o.gizmo] 시점 표시(안에 svg가 든 단추)
 * @param {(name: string | null) => void} [o.onPick] 건물을 누르거나(이름) 빈 곳을 눌렀을 때(null)
 * @param {(night: boolean) => void} [o.onNight]
 */
export function mountCampusMap(el, { background: M, paths = [], buildings, marks: MARKS = [], mode = "hero", time, fitW = .92, fitH = .46, gizmo: giz = null, onPick, onNight }) {
  const hero = mode === "hero", host = el.parentNode, root = document.documentElement;
  const still = matchMedia("(prefers-reduced-motion: reduce)").matches;
  const renderer = new THREE.WebGLRenderer({ antialias: true, alpha: true });
  renderer.setPixelRatio(Math.min(devicePixelRatio, 2)); renderer.shadowMap.enabled = true;
  // 그림자는 해나 건물이 바뀔 때만 다시 계산하고 그 사이에는 저장해 둔 것을 쓴다
  renderer.shadowMap.autoUpdate = false;
  el.prepend(renderer.domElement);
  const pins = document.createElement("div"); pins.className = "cm-pins"; el.appendChild(pins);
  // 번호와 표시의 z-index가 지도 밖의 패널과 버튼 위로 올라가지 않게 묶는다. 홈은 그대로 둔다
  if (!hero) pins.style.zIndex = "0";

  const scene = new THREE.Scene(), cam = new THREE.PerspectiveCamera(26, 1, 50, 8000), rig = new THREE.Group(), world = new THREE.Group();
  scene.add(rig); rig.add(world); world.rotation.y = TURN;
  const sky = new THREE.HemisphereLight("white", "gray", 1.9); scene.add(sky);
  const sun = new THREE.DirectionalLight("white", 2.6); sun.castShadow = true;
  sun.shadow.mapSize.setScalar(innerWidth < 520 ? 1024 : 2048); sun.shadow.normalBias = .6;
  Object.assign(sun.shadow.camera, { left: -520, right: 520, top: 520, bottom: -520, near: 10, far: 1600 });
  // 해는 지도와 같은 방향으로 돌린 틀 안에 둔다. 동쪽 +x, 남쪽 +z.
  const sunRig = new THREE.Group(); sunRig.rotation.y = TURN; rig.add(sunRig); sunRig.add(sun, sun.target);

  let night = false, live = {}, food = new Set();
  const basic = () => new THREE.MeshBasicMaterial({ depthWrite: false, side: THREE.DoubleSide });
  const mat = { land: basic(), green: basic(), water: basic(), road: basic(), walk: basic(), steps: basic(), field: basic(), lane: basic(),
    // 가는 길: 건물에 가려도 보이도록 깊이를 따지지 않고 맨 위에 그린다
    route: new THREE.MeshBasicMaterial({ depthTest: false, depthWrite: false, transparent: true, opacity: .95, side: THREE.DoubleSide }), ctx: new THREE.MeshLambertMaterial(), body: new THREE.MeshLambertMaterial(), live: new THREE.MeshLambertMaterial(), edge: new THREE.LineBasicMaterial(),
    // 밤: 벽에는 불 켜진 창, 행사 건물은 스스로 빛나고 땅에 빛이 번진다
    wall: new THREE.MeshLambertMaterial({ emissiveMap: windows(), emissive: new THREE.Color().setHSL(.11, 1, .62) }),
    liveNight: new THREE.MeshLambertMaterial({ emissiveIntensity: .75 }),
    // 밤에 지도 밑에 까는 어둠. 가운데는 짙고 둘레는 화면 바탕으로 옅어진다.
    dusk: new THREE.MeshBasicMaterial({ map: halo(.5), transparent: true, depthWrite: false }),
    glow: new THREE.MeshBasicMaterial({ map: halo(), transparent: true, opacity: .45, depthWrite: false }), liveEdge: new THREE.LineBasicMaterial(),
    // 고른 건물: 글자색으로 채우고 모서리는 바탕색
    sel: new THREE.MeshLambertMaterial(), pulse: new THREE.MeshLambertMaterial(), selEdge: new THREE.LineBasicMaterial(),
    // 마우스를 올린 건물, 목록에서 짚은 건물: 바탕색에 글자색을 조금 섞은 회색
    hover: new THREE.MeshLambertMaterial() };
  function paint() {
    const i = document.createElement("i"); document.body.appendChild(i);
    const c = {}; for (const k in TOK) { i.style.color = "var(--seed-color-" + TOK[k] + ")"; c[k] = getComputedStyle(i).color; }
    i.remove();
    ["land", "green", "water", "road", "walk", "steps", "field", "lane", "body", "live", "edge"].forEach(k => {
      // 토큰이 반투명 색이면(rgba) 투명도를 따로 옮긴다
      const a = /^rgba\((.+),\s*([\d.]+)\)$/.exec(c[k]);
      mat[k].color.set(a ? "rgb(" + a[1] + ")" : c[k]); mat[k].opacity = a ? +a[2] : 1; mat[k].transparent = !!a;
    });
    // 교내 큰 길과 운동장만 반투명 묶음에 넣어 밤에 까는 어둠(dusk) 위에 그린다. 나머지 바닥 그림은 밤에 어둠에 덮인다
    mat.field.transparent = mat.lane.transparent = true;
    mat.ctx.color.set(c.land); mat.liveEdge.color.set(c.live); mat.sel.color.copy(mat.edge.color); mat.selEdge.color.copy(mat.body.color); mat.hover.color.copy(mat.body.color).lerp(mat.edge.color, .45);
    mat.dusk.color.copy(mat.body.color); if (night) { mat.road.color.offsetHSL(0, 0, .1); mat.lane.color.offsetHSL(0, 0, -.18); mat.walk.color.offsetHSL(0, 0, .12); mat.steps.color.offsetHSL(0, 0, .1); } mat.route.color.copy(mat.live.color);
    mat.wall.color.copy(mat.body.color); mat.liveNight.color.copy(mat.live.color); mat.liveNight.emissive.copy(mat.live.color); mat.glow.color.copy(mat.live.color);
  }

  // 바닥: 교지, 녹지, 물, 길. 순서대로 겹쳐 그린다.
  const ground = new THREE.Mesh(flat([M.boundary]), mat.land);
  [ground, new THREE.Mesh(flat(M.green), mat.green), new THREE.Mesh(flat(M.water), mat.water), new THREE.Mesh(ribbons(M.roads), mat.road)]
    .forEach((m, i) => { m.renderOrder = i; world.add(m); });
  // 운동장: 이름이 찍힌 점을 품은 녹지 가운데 가장 작은 것을 더 짙은 풀색으로 칠한다
  const fieldAt = (M.areas || []).find(a => a[2] === "운동장");
  const field = fieldAt && M.green.filter(g => within(fieldAt, g)).sort((a, b) => span(a) - span(b))[0];
  if (field) { const me = new THREE.Mesh(flat([field]), mat.field); me.renderOrder = 2.5; world.add(me); }
  // 교내 큰 길: 교지 안을 지나는 찻길(종류 2)을 넓고 진하게 덧그린다
  const lanes = M.roads.filter(r => r[0] === 2 && r[1].filter(p => within(p, M.boundary)).length > r[1].length / 2);
  if (lanes.length) { const me = new THREE.Mesh(ribbons(lanes, 3), mat.lane); me.renderOrder = 3.5; world.add(me); }
  // 보행로는 가는 선, 계단은 조금 굵고 진한 선. 찻길 위에 겹쳐 그린다.
  [[1, .8, mat.walk], [2, 1.5, mat.steps]].forEach(([kind, w, mt], i) => {
    const rows = paths.filter(r => r[0] === kind); if (!rows.length) return;
    const me = new THREE.Mesh(ribbons(rows, w), mt); me.renderOrder = 4 + i; world.add(me);
  });
  const shade = new THREE.Mesh(new THREE.PlaneGeometry(4000, 4000).rotateX(-90 * RAD), new THREE.ShadowMaterial({ opacity: .36 }));
  shade.position.y = .3; shade.renderOrder = 5.5; shade.receiveShadow = true; scene.add(shade);
  const dusk = new THREE.Mesh(new THREE.PlaneGeometry(2400, 2400).rotateX(-90 * RAD), mat.dusk); dusk.position.y = -.5; dusk.renderOrder = -1; dusk.visible = false; scene.add(dusk);
  const ctx = new THREE.Mesh(solid(M.context, 9), mat.ctx); ctx.receiveShadow = true; world.add(ctx);

  const builds = buildings.map((b, i) => {
    const p = b.footprint, h = heightOf(b.floors), base = b.base || 0;
    const c = p.reduce((t, q) => [t[0] + q[0] / p.length, t[1] + q[1] / p.length], [0, 0]);
    // 덩어리 목록: 등록된 부분이 있으면 그것들이 건물이고, 없으면 바닥 윤곽을 층수만큼 세운 상자 하나다
    const blocks = b.parts && b.parts.length ? b.parts : [{ footprint: p, from: 0, to: h }];
    // 덩어리마다 몸통과 지붕. 첫 몸통이 건물의 대표 메시이고 나머지는 그 자식이라 색과 솟는 움직임을 같이 한다
    const made = blocks.flatMap(q => {
      const body = solid([q.footprint], q.to - q.from); body.translate(0, q.from, 0);
      return q.roof && q.roofHeight > 0 ? [body, roofOf(q.footprint, q.to, q.roofHeight, q.roof)] : [body];
    }).map(g => { const m = new THREE.Mesh(g, mat.body), e = new THREE.LineSegments(new THREE.EdgesGeometry(g, 30), mat.edge); m.castShadow = m.receiveShadow = true; m.add(e); return { m, e }; });
    const mesh = made[0].m, edges = made[0].e, kids = made.slice(1);
    kids.forEach(k => mesh.add(k.m)); mesh.position.y = base; world.add(mesh);
    // 땅 높이: 건물 밑에 바닥 윤곽보다 조금 넓은 둔덕을 깔아, 높은 데 놓인 건물이 떠 보이지 않게 한다
    if (base > 0) { const mound = new THREE.Mesh(solid([p.map(q => [c[0] + (q[0] - c[0]) * 1.12, c[1] + (q[1] - c[1]) * 1.12])], base), mat.ctx); mound.castShadow = mound.receiveShadow = true; world.add(mound); }
    const rise = Math.max(...blocks.map(q => q.to + (q.roof ? q.roofHeight || 0 : 0)));
    const far = Math.max(...p.map(q => Math.hypot(q[0] - c[0], q[1] - c[1]))) * 2.2, glow = new THREE.Mesh(new THREE.PlaneGeometry(far * 2, far * 2).rotateX(-90 * RAD), mat.glow);
    glow.position.set(c[0], .5, c[1]); glow.renderOrder = 6; glow.visible = false; world.add(glow);
    return { n: b.name, mesh, edges, kids, glow, base, top: new THREE.Vector3(c[0], base + rise, c[1]), delay: .15 + i * .03, pin: null, no: b.no == null ? null : b.no, num: null };
  });

  // 돌린 교지의 가운데를 원점에 둔다
  world.updateMatrixWorld(true);
  const box = new THREE.Box3().setFromObject(ground);
  // 역과 문 표시도 처음 화면에 들어오게 범위에 넣는다
  // 홈(hero)은 표시가 있어도 지도 크기를 바꾸지 않는다
  if (!hero) MARKS.forEach(k => box.expandByPoint(new THREE.Vector3(k.x, 0, k.y).applyMatrix4(world.matrixWorld)));
  const size = box.getSize(new THREE.Vector3()), mid = box.getCenter(new THREE.Vector3());
  world.position.set(-mid.x, 0, -mid.z);

  let W = 0, H = 0, D = 1, tx = 0, tz = 0, zoom = 1, yaw = 0, tilt = EL, tiltTo = EL, padL = 0, padB = 0, shadowDirty = true, wasRising = true, sel = new Set(), hint = new Set();
  // 카메라만 움직인다. 해와 건물이 서로 그대로라 그림자를 다시 계산하지 않아도 된다.
  // padL·padB: 패널이나 바텀시트가 가린 폭과 높이. 그만큼 지도를 비켜 그린다.
  function aim() {
    const t = Math.tan(cam.fov / 2 * RAD);
    if (hero) {
      // 폭마다 확대와 위치가 다르다. 좁을수록 제목이 지도 위를 덮으므로 지도를 크게 잡고 아래로 내린다.
      const z = W < 520 ? 1.35 : W < 761 ? 1.15 : W < 1024 ? 1.05 : fitW * .82, down = W < 761 ? .13 : W < 1024 ? .08 : .03;
      // 좁은 화면은 더 위에서 본다. 낮게 보면 땅 끝이 제목까지 내려와, 밤에 흰 제목이 밝은 하늘에 묻힌다
      const e = W < 761 ? 38 * RAD : EL;
      D = Math.max(size.x / (z * 2 * t * cam.aspect), size.z * Math.sin(e) / (fitH * 2 * t));
      tz = -down * 2 * D * t / Math.sin(e);
      cam.position.set(-Math.sin(yaw) * D * Math.cos(e), D * Math.sin(e), tz + Math.cos(yaw) * D * Math.cos(e)); cam.lookAt(0, 0, tz); cam.updateProjectionMatrix();
      return;
    }
    D = Math.max(size.x / (.86 * 2 * t * (W - padL) / H), size.z * Math.sin(tilt) / (.74 * 2 * t * (H - padB) / H)) / zoom;
    cam.position.set(tx + Math.sin(yaw) * D * Math.cos(tilt), D * Math.sin(tilt), tz + Math.cos(yaw) * D * Math.cos(tilt)); cam.lookAt(tx, 0, tz);
    cam.setViewOffset(W, H, -padL / 2, padB / 2, W, H);
    pins.classList.toggle("is-near", zoom >= 1.6); drawGizmo();
  }
  // 시점 표시: 땅에 놓인 나침반. 동서남북이 지금 화면에서 어느 쪽인지 보이고, 기울일수록 고리가 납작해진다.
  const axes = [];
  function drawGizmo() {
    if (!giz) return;
    if (!axes.length) [["n", 0, -1], ["e", 1, 0], ["s", 0, 1], ["w", -1, 0]].forEach(([k, x, z]) => {
      axes.push({ d: new THREE.Vector3(x, 0, z).transformDirection(world.matrixWorld), dot: giz.querySelector('[data-axis="' + k + '"]') });
    });
    cam.updateMatrixWorld();
    const e = cam.matrixWorld.elements, line = giz.querySelector("line");
    giz.querySelector("ellipse").setAttribute("ry", (24 * Math.sin(tilt)).toFixed(1));
    axes.forEach((a, i) => {
      const x = ((a.d.x * e[0] + a.d.y * e[1] + a.d.z * e[2]) * 24).toFixed(1), y = (-(a.d.x * e[4] + a.d.y * e[5] + a.d.z * e[6]) * 24).toFixed(1);
      a.dot.setAttribute("transform", "translate(" + x + " " + y + ")");
      if (!i) { line.setAttribute("x2", x); line.setAttribute("y2", y); }
    });
  }
  // 돌리기: 가로로 끌면 방향, 세로로 끌면 기울기(20도 ~ 위에서 보기)
  function turn(dx, dy) { yaw -= dx * .008; tilt = tiltTo = Math.max(20 * RAD, Math.min(89 * RAD, tilt + dy * .006)); aim(); kick(); }
  function fit() {
    W = el.clientWidth; H = el.clientHeight; if (!W || !H) return;
    renderer.setSize(W, H, false); cam.aspect = W / H;
    padL = Math.min(+el.dataset.padL || 0, W * .6); padB = Math.min(+el.dataset.padB || 0, H * .7);
    aim();
  }
  const clamp = (x, lim) => Math.max(-lim, Math.min(lim, x));
  function setZoom(z) { zoom = Math.max(1, Math.min(5, z)); if (zoom === 1) tx = tz = 0; aim(); kick(); }
  // 몸통과 부분 덩어리를 같은 색으로 칠한다
  function skin(o, body, edge) { o.mesh.material = body; o.kids.forEach(k => { k.m.material = body; }); if (edge) { o.edges.material = edge; o.kids.forEach(k => { k.e.material = edge; }); } }
  // 건물 하나의 칠: 고름 > 마우스 올림·목록에서 짚음 > 행사 있음 > 보통
  function style(o) {
    const l = live[o.n], s = sel.has(o.n), h = !hero && !s && (o === hover || hint.has(o.n));
    skin(o, s ? mat.sel : h ? mat.hover : l ? (night ? mat.liveNight : mat.live) : night ? [mat.body, mat.wall] : mat.body, s ? mat.selEdge : l && !h ? mat.liveEdge : mat.edge);
    o.glow.visible = night && !!l && !s && !h;
  }
  // 이름표의 글은 서버가 준 것이라 글자로만 넣는다
  function relabel() {
    pins.textContent = ""; pins.appendChild(tip); pins.appendChild(pulseTip); marks.forEach(k => pins.appendChild(k.p)); builds.forEach(o => o.num && pins.appendChild(o.num));
    builds.forEach(o => {
      const l = live[o.n], s = sel.has(o.n), h = !s && hint.has(o.n);
      style(o); o.pin = o.box = null;
      if (!l && !s && !h) return;
      const p = document.createElement("p"), b = document.createElement("b"); p.className = "cm-pin"; p.appendChild(document.createElement("i"));
      if (s) { p.classList.add("is-sel"); b.textContent = o.n; } else if (h || W < 761 || sel.size) b.textContent = o.n; else { const w = document.createElement("span"); b.textContent = l[0] + " "; w.textContent = l[1]; b.appendChild(w); }
      p.appendChild(b); pins.appendChild(p); o.pin = p;
      // 짚어 보이는 동안에는 그 건물의 행사 이름표를 숨겨 건물 이름과 겹치지 않게 한다
      if (pulse && pulse.o === o) p.classList.add("is-off");
    });
    marks.forEach(k => { k.box = null; }); // 화면 폭에 따라 표시 모양이 달라진다
  }
  // 밝게 보기는 늘 낮, 어둡게 보기는 늘 밤이다. 밤에는 해와 그림자를 끈다
  function placeSun() {
    const s = daySun(time), e = s.altitude;
    night = isDark();
    sun.position.set(Math.sin(s.azimuth) * Math.cos(e), Math.sin(e), -Math.cos(s.azimuth) * Math.cos(e)).multiplyScalar(900);
    sun.visible = shade.visible = !night; dusk.visible = night;
    sky.intensity = night ? 2.3 : Math.max(1.2, Math.PI - sun.intensity * Math.sin(e));
  }

  // 건물에 마우스를 올리면(휴대폰은 누르면) 이름이 뜬다
  // 건물 번호: 학교 캠퍼스 맵의 번호. 이름 있는 건물 위에 붙고(관심 지도는 thinNums가 골라 띄운다), 학교 지도에 번호가 없는 건물은 건물 아이콘을 넣는다
  builds.forEach(o => { if (o.no === null && !o.n) return; const p = document.createElement("p"), b = document.createElement("b"); p.className = "cm-pin cm-num"; p.appendChild(b); o.num = p;
    if (o.no !== null) { b.textContent = String(o.no); return; }
    const svg = document.createElementNS("http://www.w3.org/2000/svg", "svg"), path = document.createElementNS(svg.namespaceURI, "path");
    svg.setAttribute("class", "gi"); svg.setAttribute("viewBox", "0 0 24 24"); path.setAttribute("d", BUILDING_ICON); svg.appendChild(path); b.appendChild(svg);
  });
  const tip = document.createElement("p"), tipText = document.createElement("b"), ray = new THREE.Raycaster(), ptr = new THREE.Vector2(), meshes = builds.flatMap(o => [o.mesh, ...o.kids.map(k => k.m)]);
  tip.className = "cm-pin"; tip.hidden = true; tip.appendChild(tipText);
  let hover = null;
  // 짚어 보이기: 건물 하나가 천천히 짙어졌다 돌아오기를 PULSE_N번 하고 끝난다
  const PULSE_MS = 3600, PULSE_N = 3, pulseTip = document.createElement("p"), pulseText = document.createElement("b"), pulseBase = new THREE.Color();
  pulseTip.className = "cm-pin cm-pulse"; pulseTip.hidden = true; pulseTip.appendChild(pulseText);
  let pulse = null;
  const blockers = meshes.concat(ctx), w2 = new THREE.Vector3();
  const marks = MARKS.map(k => {
    const p = document.createElement("p"), b = document.createElement("b"); p.className = "cm-pin cm-mark cm-mark-" + k.k; b.textContent = k.t; p.appendChild(b);
    if (!hero) p.style.zIndex = "100001"; // 관심 지도에서는 장소 표시를 번호와 점보다 위에 둔다
    return { p, at: new THREE.Vector3(k.x, 0, k.y) };
  });
  // 화면의 그 자리에 있는 건물. 이름이 없는 건물과 빈 땅은 null이다
  function at(e) {
    let o = null;
    // 지도 위에 얹힌 질문창 같은 것 위에서는 건물을 짚지 않는다
    if (e && !(e.target instanceof Element && e.target.closest("[data-map-cover]"))) {
      const r = el.getBoundingClientRect();
      ptr.set((e.clientX - r.left) / r.width * 2 - 1, 1 - (e.clientY - r.top) / r.height * 2); ray.setFromCamera(ptr, cam);
      const hit = ray.intersectObjects(meshes, false)[0];
      o = hit && builds.find(b => b.mesh === hit.object || b.kids.some(k => k.m === hit.object)); if (o && !o.n) o = null;
    }
    return o || null;
  }
  function pick(e) {
    const o = at(e);
    if (o === hover) return;
    if (hover && hover.pin) hover.pin.classList.remove("is-off");
    const prev = hover; hover = o; if (prev) style(prev); if (hover) style(hover); tip.hidden = !hover || sel.has(hover.n); host.style.cursor = hover ? "pointer" : "";
    if (hover) { tipText.textContent = hover.n; if (hover.pin) hover.pin.classList.add("is-off"); }
    kick();
  }
  let raf = 0, seen = true, px = 0;
  const t0 = performance.now(), v = new THREE.Vector3();
  const NUM_GAP = 24; // 번호 동그라미(20px + 테두리)가 서로 닿지 않는 거리
  const NUM_ALL_ZOOM = 1.5; // 이만큼 확대하면 행사가 없는 건물도 자리가 있으면 번호를 띄운다(확대 버튼 한 번)
  const place = (p, at) => { at.project(cam); const x = (at.x + 1) / 2 * W, y = (1 - at.y) / 2 * H; p.style.transform = "translate(" + x.toFixed(1) + "px," + y.toFixed(1) + "px)"; return [x, y]; };
  // 글상자가 기준점에서 얼마나 떨어져 있는지 [왼쪽, 위, 폭, 높이]. 화면을 옮겨도 그대로라 이름표를 새로 만들었을 때만 잰다
  const boxOf = p => { const a = p.getBoundingClientRect(), b = p.lastChild.getBoundingClientRect(); return [b.left - a.left, b.top - a.top, b.width, b.height]; };
  // 장소 표시가 차지한 자리. 6: 땅에 찍는 점까지
  const markSpots = () => marks.filter(k => !k.p.style.visibility).map(k => { const [x, y, w] = k.box || (k.box = boxOf(k.p)); return [k.xy[0] + x, k.xy[1] + y, w, 6 - y]; });
  const hits = (taken, x, y, w, h) => taken.some(([l, t, tw, th]) => x < l + tw && x + w > l && y < t + th && y + h > t);
  const tagBox = o => [o.sx - 20, o.up ? o.sy - NUM_GAP / 2 - 20 : o.sy + NUM_GAP / 2, 40, 20]; // "식당" 꼬리표가 차지한 자리
  const covered = (taken, x, y, w, h) => taken.reduce((sum, [l, t, tw, th]) => sum + Math.max(0, Math.min(x + w, l + tw) - Math.max(x, l)) * Math.max(0, Math.min(y + h, t + th) - Math.max(y, t)), 0);
  // 관심 지도의 번호: 행사나 식당이 있는 건물만 띄우고 나머지는 점으로 둔다. 번호끼리나 장소 표시와 겹치는 것도 점이다. 고르거나 짚은 건물은 늘 띄우고 장소 표시 위에 둔다
  function thinNums(nums) {
    const marked = markSpots(), taken = [...marked], must = o => sel.has(o.n) || hint.has(o.n) || o === hover, rank = o => must(o) ? 0 : live[o.n] || food.has(o.n) ? 1 : 2;
    nums.sort((a, b) => rank(a) - rank(b) || a.far - b.far).forEach(o => {
      const x = o.sx - NUM_GAP / 2, y = o.sy - NUM_GAP / 2;
      const show = must(o) || (!!(live[o.n] || food.has(o.n) || zoom >= NUM_ALL_ZOOM) && !hits(taken, x, y, NUM_GAP, NUM_GAP));
      o.dot = !show; o.num.classList.toggle("is-dot", !show);
      if (show) taken.push([x, y, NUM_GAP, NUM_GAP]); else o.num.style.zIndex = "0";
      if (must(o)) o.num.style.zIndex = "100002"; // 장소 표시(100001)보다 위
      // 꼬리표는 번호의 아래와 위 가운데 장소 표시에 덜 가리는 쪽에 단다
      if (food.has(o.n)) {
        const [below, above] = [false, true].map(up => { o.up = up; return covered(marked, ...tagBox(o)); });
        o.up = above < below; o.num.classList.toggle("tag-up", o.up); taken.push(tagBox(o));
      }
    });
  }
  // 이름표가 번호, 장소 표시, 다른 이름표를 가리거나 가려지지 않는 자리로 옮긴다. 건물 위(원래 자리), 아래, 양옆, 비스듬히, 더 먼 위아래 순서로 본다
  function dodge() {
    const taken = builds.filter(o => o.num && !o.dot).map(o => [o.sx - NUM_GAP / 2, o.sy - NUM_GAP / 2, NUM_GAP, NUM_GAP]).concat(builds.filter(o => o.num && food.has(o.n)).map(tagBox), markSpots());
    builds.forEach(o => {
      if (!o.pin) return;
      const [x0, y0, w, h] = o.box || (o.box = boxOf(o.pin)), [ax, ay] = o.xy, mid = -w / 2, side = 14;
      const spots = [[x0, y0]];
      [0, 1, 2].forEach(n => {
        const up = y0 - n * (h + 4), down = side + n * (h + 4);
        spots.push([mid, up], [mid, down]);
        if (!n) spots.push([side, -h / 2], [-side - w, -h / 2]);
        spots.push([-side, up], [side - w, up], [-side, down], [side - w, down]);
      });
      // 모두 막혔으면 원래 자리에 둔다. padL·padB는 패널과 시트가 가린 곳이다
      const [x, y] = spots.find(([x, y]) => ax + x >= padL && ax + x + w <= W && ay + y >= 0 && ay + y + h <= H - padB
        && !hits(taken, ax + x, ay + y, w, h)) || spots[0];
      o.pin.lastChild.style.translate = (x - x0).toFixed(1) + "px " + (y - y0).toFixed(1) + "px";
      taken.push([ax + x, ay + y, w, h]);
    });
  }
  function frame(now) {
    raf = 0;
    const t = (now - t0) / 1000;
    // 움직이는 것이 남아 있을 때만 다음 프레임을 잡는다. 가만히 있으면 마지막 그림이 그대로 남는다.
    let moving = false;
    builds.forEach(o => { const k = still ? 1 : Math.min(1, Math.max(0, (t - o.delay) / .9)); if (k < 1) moving = true; o.mesh.scale.y = Math.max(.001, 1 - Math.pow(1 - k, 3)); });
    if (pulse) {
      const k = (performance.now() - pulse.t0) / PULSE_MS, o = pulse.o;
      if (k >= 1) { pulse = null; pulseTip.hidden = true; if (o.pin) o.pin.classList.remove("is-off"); style(o); }
      else {
        // 움직임을 줄였으면 출렁이지 않고 짙은 채로 있다가 돌아온다
        const a = still ? 1 : (1 - Math.cos(k * PULSE_N * 2 * Math.PI)) / 2;
        mat.pulse.color.copy(pulseBase).lerp(mat.sel.color, a * .85); skin(o, mat.pulse);
        pulseTip.style.opacity = String(Math.min(1, k * 8, (1 - k) * 8)); moving = true;
      }
    }
    if (moving || wasRising || shadowDirty) renderer.shadowMap.needsUpdate = true;
    wasRising = moving; shadowDirty = false;
    if (hero) {
      const d = still ? 0 : px * 7 * RAD - yaw;
      if (Math.abs(d) > .0004) { yaw += d * .1; aim(); moving = true; }
    } else {
      const dt = tiltTo - tilt;
      if (dt) { tilt = still || Math.abs(dt) < .003 ? tiltTo : tilt + dt * .16; aim(); moving = moving || tilt !== tiltTo; }
    }
    renderer.render(scene, cam);
    builds.forEach(o => {
      if (!o.pin && !o.num && o !== hover) return;
      v.copy(o.top); v.y = o.base + (v.y - o.base) * o.mesh.scale.y; v.applyMatrix4(world.matrixWorld);
      if (o.pin) o.xy = place(o.pin, v.clone());
      if (o.num) {
        // 앞 건물에 가린 번호는 숨기지 않고 비치게 하고, 가까운 건물의 번호가 위에 오게 한다
        const far = v.distanceTo(cam.position); ray.set(cam.position, w2.copy(v).sub(cam.position).normalize()); ray.far = far - 4;
        o.num.style.opacity = ray.intersectObjects(blockers, false).length ? ".6" : ""; ray.far = Infinity;
        o.num.style.zIndex = String(Math.max(0, Math.round(100000 - far * 10)));
        w2.copy(v).project(cam); o.far = far; o.sx = (w2.x + 1) / 2 * W; o.sy = (1 - w2.y) / 2 * H;
      }
      if (o === hover) place(tip, v);
    });
    if (pulse) { v.copy(pulse.o.top); v.y = pulse.o.base + (v.y - pulse.o.base) * pulse.o.mesh.scale.y; v.applyMatrix4(world.matrixWorld); place(pulseTip, v); }
    marks.forEach(k => {
      v.copy(k.at).applyMatrix4(world.matrixWorld);
      // 카메라에서 표시까지 가는 길에 건물이 있으면 가린 것이다
      const far = v.distanceTo(cam.position); ray.set(cam.position, w2.copy(v).sub(cam.position).normalize()); ray.far = far - 4;
      k.p.style.visibility = ray.intersectObjects(blockers, false).length ? "hidden" : ""; ray.far = Infinity;
      k.xy = place(k.p, v);
    });
    // 홈은 번호끼리 겹치면 뒤 건물의 번호를 옆으로 밀어 둘 다 보이게 한다. 가까운 건물부터 자리를 잡는다
    const nums = builds.filter(o => o.num).sort((a, b) => a.far - b.far);
    if (!hero) thinNums(nums);
    else nums.forEach((o, i) => {
      for (let k = 0; k < i; k++) {
        const q = nums[k], dx = o.sx - q.sx, dy = o.sy - q.sy, d = Math.hypot(dx, dy);
        if (d < NUM_GAP) { const s = d > .01 ? NUM_GAP / d : 0; o.sx = q.sx + (s ? dx * s : 0); o.sy = q.sy + (s ? dy * s : -NUM_GAP); }
      }
    });
    nums.forEach(o => { o.num.style.transform = "translate(" + o.sx.toFixed(1) + "px," + o.sy.toFixed(1) + "px)"; });
    // 홈은 그대로 둔다. 마우스를 따라 도는 동안 이름표가 자리를 바꾸면 어지럽고, 지도 위에 얹힌 글은 여기서 알 수 없다
    if (!hero) dodge();
    if (seen && moving) raf = requestAnimationFrame(frame);
  }
  function kick() { if (!raf) raf = requestAnimationFrame(frame); }

  const stop = new AbortController(), on = { signal: stop.signal };
  const watch = [
    new ResizeObserver(() => { const n = W < 761; fit(); if (n !== W < 761) relabel(); kick(); }),
    new IntersectionObserver(e => { seen = e[0].isIntersecting; if (seen) kick(); }),
    // 밝게·어둡게를 바꾸면 지도도 바로 낮과 밤이 바뀐다
    new MutationObserver(() => { placeSun(); paint(); relabel(); shadowDirty = true; kick(); if (onNight) onNight(night); }),
  ];
  watch[0].observe(el); watch[1].observe(el); watch[2].observe(root, { attributes: true, attributeFilter: ["data-seed-color-mode"] });

  if (hero) {
    host.addEventListener("pointermove", e => { if (e.pointerType === "mouse") px = (e.clientX / innerWidth - .5) * 2; pick(e); kick(); }, on);
    let down = [0, 0];
    host.addEventListener("pointerdown", e => { down = [e.clientX, e.clientY]; pick(e); }, on);
    // 휴대폰에서 밀어서 스크롤하면 브라우저가 click을 보내지 않는다. 마우스로 끈 것만 여기서 거른다
    if (onPick) host.addEventListener("click", e => {
      if (e.target.closest("a, button, [data-map-cover]") || Math.hypot(e.clientX - down[0], e.clientY - down[1]) > 6) return;
      const o = at(e); onPick(o && o.n);
    }, on);
    host.addEventListener("pointerleave", () => pick(null), on);
  } else {
    // 끌면 옮기고, 두 손가락이나 휠로 확대하고, 제자리에서 떼면 건물을 고른다
    const P = new Map(); let moved = 0, pinch = 0, spin = false;
    el.addEventListener("pointerdown", e => { el.setPointerCapture(e.pointerId); P.set(e.pointerId, [e.clientX, e.clientY]); if (P.size === 1) { moved = 0; spin = e.shiftKey || e.button === 2; } pinch = 0; }, on);
    el.addEventListener("contextmenu", e => e.preventDefault(), on);
    el.addEventListener("pointermove", e => {
      const p = P.get(e.pointerId);
      if (!p) { if (e.pointerType === "mouse") pick(e); return; }
      const dx = e.clientX - p[0], dy = e.clientY - p[1]; p[0] = e.clientX; p[1] = e.clientY; moved += Math.abs(dx) + Math.abs(dy);
      if (P.size === 2) { const [a, b] = [...P.values()], d = Math.hypot(a[0] - b[0], a[1] - b[1]); if (pinch) setZoom(zoom * d / pinch); pinch = d; }
      else if (moved > 6 && spin) turn(dx, dy);
      else if (moved > 6 && zoom > 1) {
        const u = 2 * D * Math.tan(cam.fov / 2 * RAD) / H, a = -dx * u, f = dy * u / Math.sin(tilt), c = Math.cos(yaw), s = Math.sin(yaw);
        tx = clamp(tx + a * c - f * s, size.x / 2); tz = clamp(tz - a * s - f * c, size.z / 2); aim(); kick();
      }
    }, on);
    const up = e => {
      if (!P.delete(e.pointerId)) return; pinch = 0;
      if (e.type !== "pointerup" || moved > 6 || P.size) return;
      pick(e); const name = hover ? hover.n : null; if (e.pointerType !== "mouse") pick(null);
      if (onPick) onPick(name);
    };
    el.addEventListener("pointerup", up, on); el.addEventListener("pointercancel", up, on);
    el.addEventListener("pointerleave", () => { if (!P.size) pick(null); }, on);
    el.addEventListener("wheel", e => { e.preventDefault(); setZoom(zoom * Math.exp(-e.deltaY * .0015)); }, { signal: stop.signal, passive: false });
    if (giz) {
      let g = null, gm = 0;
      const home = () => { yaw = 0; tilt = tiltTo = EL; aim(); kick(); };
      giz.addEventListener("pointerdown", e => { giz.setPointerCapture(e.pointerId); g = [e.clientX, e.clientY]; gm = 0; }, on);
      giz.addEventListener("pointermove", e => { if (!g) return; const dx = e.clientX - g[0], dy = e.clientY - g[1]; g = [e.clientX, e.clientY]; gm += Math.abs(dx) + Math.abs(dy); if (gm > 4) turn(dx * 1.6, dy * 1.6); }, on);
      giz.addEventListener("pointerup", () => { if (g && gm <= 4) home(); g = null; }, on);
      giz.addEventListener("pointercancel", () => { g = null; }, on);
      giz.addEventListener("keydown", e => {
        const k = { ArrowLeft: [12, 0], ArrowRight: [-12, 0], ArrowUp: [0, 12], ArrowDown: [0, -12] }[e.key];
        if (k) { e.preventDefault(); turn(k[0], k[1]); } else if (e.key === "Enter" || e.key === " ") { e.preventDefault(); home(); }
      }, on);
    }
  }

  // 해 위치는 들어온 시각으로 정한다. 새로 고치거나 다시 들어오면 그때 다시 정해진다.
  placeSun(); paint(); fit(); relabel(); kick();
  if (onNight) onNight(night);

  let routeMesh = null;
  return {
    /** 행사가 있는 건물: { 건물 이름: [행사 이름, 때] } */
    setLive(next) { live = next || {}; relabel(); kick(); },
    // 식당 건물은 "식당" 꼬리표를 단다. 번호 자리가 겹치면 점에 꼬리표만 남는다
    setFood(names) { food = new Set(names); builds.forEach(o => o.num && o.num.classList.toggle("cm-food", food.has(o.n))); kick(); },
    /** 건물 하나를 잠깐 짚어 보인다. 천천히 짙어졌다 돌아오기를 몇 번 하고 저절로 끝난다. */
    pulse(name) {
      if (pulse) { const prev = pulse.o; pulse = null; if (prev.pin) prev.pin.classList.remove("is-off"); style(prev); }
      const o = builds.find(b => b.n === name); pulseTip.hidden = !o; if (!o) return;
      pulseBase.copy(live[o.n] ? mat.live.color : mat.body.color); pulseText.textContent = o.n; pulseTip.style.opacity = "0";
      if (o.pin) o.pin.classList.add("is-off"); pulse = { o, t0: performance.now() }; kick();
    },
    /** 건물 고르기(이름들). 확대해 있으면 첫 건물로 옮겨 간다. */
    select(names) {
      sel = new Set(names); relabel();
      const o = zoom > 1 && builds.find(b => b.n === names[0]);
      if (o) { v.copy(o.top).applyMatrix4(world.matrixWorld); tx = clamp(v.x, size.x / 2); tz = clamp(v.z, size.z / 2); aim(); }
      kick();
    },
    /** 목록의 줄에 마우스를 올렸을 때 그 건물들을 옅게 짚는다 */
    hint(names) { hint = new Set(names); relabel(); kick(); },
    /** 가는 길: 지도 좌표의 점들을 받아 굵은 선으로 그린다. 빈 값이면 지운다. */
    route(pts) {
      if (routeMesh) { world.remove(routeMesh); routeMesh.geometry.dispose(); routeMesh = null; }
      if (pts && pts.length > 1) { routeMesh = new THREE.Mesh(ribbons([[0, pts]], 2.6), mat.route); routeMesh.position.y = .6; routeMesh.renderOrder = 9; world.add(routeMesh); }
      kick();
    },
    zoom(f) { setZoom(zoom * f); },
    flat(on2d) { tiltTo = on2d ? 89 * RAD : EL; kick(); },
    /** 패널이나 시트가 가린 만큼 지도를 비켜 그린다 */
    pad(left, bottom) { el.dataset.padL = left; el.dataset.padB = bottom; fit(); kick(); },
    /** 화면을 떠날 때 부른다. 그리기를 멈추고 그래픽 메모리를 돌려준다. */
    dispose() {
      cancelAnimationFrame(raf); stop.abort(); watch.forEach(w => w.disconnect());
      scene.traverse(o => { if (o.geometry) o.geometry.dispose(); });
      Object.values(mat).forEach(m => { if (m.map) m.map.dispose(); if (m.emissiveMap) m.emissiveMap.dispose(); m.dispose(); });
      shade.material.dispose(); renderer.dispose(); renderer.domElement.remove(); pins.remove(); host.style.cursor = "";
    },
  };
}
