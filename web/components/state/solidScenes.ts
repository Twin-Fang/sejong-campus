// 상태 화면의 입체 그림 다섯 가지. 두께는 같은 모양을 겹쳐서 내고, 색은 두 톤 면으로만 낸다(StateScreen.module.css).
export type SolidName = "lost" | "gone" | "saved" | "fail" | "crash";
/** 한 번의 행동(period초)을 되풀이한다. p는 이번 바퀴에서 지난 초, t는 처음부터 지난 초 */
export type SolidScene = { period: number; draw: (p: number, t: number) => void };

const FACE = "var(--st-face)", SIDE = "var(--st-side)", PAPER = "var(--st-paper)", EDGE = "var(--st-edge)";
const f = (n: number) => n.toFixed(2);
const clamp = (v: number) => Math.max(0, Math.min(1, v));
const part = (p: number, from: number, to: number) => clamp((p - from) / (to - from));
const ease = (u: number) => u * u * (3 - 2 * u);
const mix = (a: number, b: number, u: number) => a + (b - a) * u;
// 착지 뒤에 눌렸다가 잦아든다
const wobble = (u: number) => (u < 0 ? 0 : Math.exp(-9 * u) * Math.sin(18 * u));
const bump = (u: number, len: number) => (u < 0 || u > len ? 0 : Math.sin((Math.PI * u) / len));
const TAU = Math.PI * 2;

function el(parent: Element, tag: string, attrs: Record<string, string | number> = {}): SVGElement {
  const node = document.createElementNS("http://www.w3.org/2000/svg", tag);
  for (const [k, v] of Object.entries(attrs)) node.setAttribute(k, String(v));
  parent.appendChild(node);
  return node;
}

function solid(parent: Element, d: string, face: string, side: string, depth: number, rule?: "evenodd") {
  const g = el(parent, "g");
  // 선 굵기를 고정해야 옆으로 90도 돌았을 때도 두께가 남는다
  const layer = (color: string) => el(g, "path", { d, "vector-effect": "non-scaling-stroke", style: `fill:${color};stroke:${color};stroke-width:2;stroke-linejoin:round`, ...(rule ? { "fill-rule": rule } : {}) });
  for (let i = 0; i < depth; i++) layer(side);
  layer(face);
  return {
    g,
    // turn: 옆으로 돌린 각도(라디안). 두께가 반대쪽으로 드러난다
    place(x: number, y: number, turn = 0, rot = 0, sx = 1, sy = 1) {
      g.setAttribute("transform", `translate(${f(x)} ${f(y)}) rotate(${f(rot)}) scale(${f(sx)} ${f(sy)})`);
      const ox = Math.sin(turn) * depth * 0.9, c = Math.cos(turn);
      // 앞면 위에 얹은 무늬는 앞면과 같이 움직인다(k = 0)
      Array.from(g.children).forEach((node, i) => {
        const k = Math.max(0, 1 - i / depth);
        node.setAttribute("transform", `translate(${f(ox * k)} ${f(k * depth * 0.25)}) scale(${f(c)} 1)`);
      });
    },
  };
}
const circle = (cy: number, r: number, sweep: 0 | 1) => `M${-r} ${cy}A${r} ${r} 0 1 ${sweep} ${r} ${cy}A${r} ${r} 0 1 ${sweep} ${-r} ${cy}Z`;

export const SOLID: Record<SolidName, (svg: SVGSVGElement) => SolidScene> = {
  // 없는 주소: 핀이 웅크렸다가 한 바퀴 돌며 뛰고, 착지하면 바닥판도 눌린다
  lost(svg) {
    const tile = solid(svg, "M-70-12 0-34 70-12 0 14Z", PAPER, EDGE, 10);
    const pin = solid(svg, "M0 0C-10-14-42-40-42-68A42 42 0 1 1 42-68C42-40 10-14 0 0Z" + circle(-68, 16, 0), FACE, SIDE, 16, "evenodd");
    return { period: 2.6, draw(p) {
      const u = part(p, 0.68, 1.43), land = p - 1.43;
      let sq = 0.12 * ease(part(p, 0.5, 0.68));
      if (p >= 0.68) sq = mix(0.12, -0.09 * Math.abs(1 - 2 * u), part(p, 0.68, 0.75));
      if (land >= 0) sq = 0.34 * wobble(land) - 0.09 * (1 - part(p, 1.43, 1.48));
      const dip = 14 * wobble(land);
      tile.place(120, 158 + dip);
      pin.place(120, 146 + dip - 4 * 48 * u * (1 - u), u < 1 ? TAU * ease(u) : 0, 0, 1 + sq * 0.7, 1 - sq);
    } };
  },
  // 못 찾음: 돋보기가 줄을 하나씩 짚는다
  gone(svg) {
    const paper = solid(svg, "M-46-62H26L46-42V56A8 8 0 0 1 38 64H-38A8 8 0 0 1-46 56Z", PAPER, EDGE, 10);
    [-30, -8, 14].forEach((y) => el(paper.g, "rect", { x: -30, y, width: y > 0 ? 34 : 56, height: 8, rx: 4, style: `fill:${EDGE}` }));
    const handle = solid(svg, "M16 24 24 16 54 46A6 6 0 0 1 46 54Z", SIDE, SIDE, 10);
    const lens = solid(svg, circle(0, 34, 0) + circle(0, 21, 1), FACE, SIDE, 10);
    const spots = [[138, 104], [96, 64], [128, 86], [94, 108]];
    return { period: 4.8, draw(p) {
      paper.place(108, 92, 0.18);
      const i = Math.floor(p / 1.2) % 4, u = ease(part(p % 1.2, 0.55, 1.2));
      const [ax, ay] = spots[i], [bx, by] = spots[(i + 1) % 4];
      const x = mix(ax, bx, u), y = mix(ay, by, u) - 9 * Math.sin(Math.PI * u), rot = (bx - ax) * 0.16 * Math.sin(Math.PI * u);
      handle.place(x, y, 0, rot);
      lens.place(x, y, 0, rot);
    } };
  },
  // 저장이 비었음: 책갈피가 떠 있다가 한 바퀴 돌고 반짝인다
  saved(svg) {
    const book = solid(svg, "M-32-58H32A10 10 0 0 1 42-48V58L0 30-42 58V-48A10 10 0 0 1-32-58Z", FACE, SIDE, 18);
    const star = "M0-12C2-4 4-2 12 0 4 2 2 4 0 12-2 4-4 2-12 0-4-2-2-4 0-12Z";
    const stars = [[50, 44], [194, 66], [176, 148]].map((at) => ({ shape: solid(svg, star, FACE, SIDE, 5), at }));
    return { period: 3.2, draw(p, t) {
      const u = part(p, 0.6, 1.55);
      book.place(120, 92 + Math.sin(t * 2.2) * 4 - 4 * 20 * u * (1 - u), 0.28 + (u < 1 ? TAU * ease(u) : 0));
      stars.forEach(({ shape, at: [x, y] }, i) => {
        const k = 0.6 + 0.65 * bump(p - 1.35 - i * 0.16, 0.55);
        shape.place(x, y, 0, 0, k, k);
      });
    } };
  },
  // 불러오기 실패: 플러그가 뒤로 당겼다가 달려들고, 번쩍한 뒤 튕겨 나온다
  fail(svg) {
    const left = solid(svg, "M-70-8H-34V-28A8 8 0 0 1-26-36H0A8 8 0 0 1 8-28V-22H22A5 5 0 0 1 22-12H8V12H22A5 5 0 0 1 22 22H8V28A8 8 0 0 1 0 36H-26A8 8 0 0 1-34 28V8H-70A8 8 0 0 1-70-8Z", FACE, SIDE, 14);
    const right = solid(svg, "M70-8H34V-28A8 8 0 0 0 26-36H0A8 8 0 0 0-8-28V28A8 8 0 0 0 0 36H26A8 8 0 0 0 34 28V8H70A8 8 0 0 0 70-8Z", PAPER, EDGE, 14);
    const spark = solid(svg, "M4-22-10 4H0L-4 22 12-6H2Z", FACE, SIDE, 4);
    return { period: 2.8, draw(p) {
      const hit = p - 0.85;
      let go = -7 * ease(part(p, 0.1, 0.5));
      if (p >= 0.5) go = mix(-7, 34, part(p, 0.5, 0.85) ** 2);
      if (hit >= 0) go = 34 * Math.exp(-4.5 * hit) * Math.cos(9 * hit) * (1 - part(p, 2.2, 2.8));
      left.place(57 + go, 100, 0.3);
      right.place(169 - go, 100, -0.3);
      const k = 1.25 * bump(hit, 0.45);
      spark.g.style.display = k > 0.05 ? "" : "none";
      spark.place(120, 50, 0, 8, k, k);
    } };
  },
  // 화면 오류: 고깔이 밑판 모서리를 축으로 흔들리다 선다
  crash(svg) {
    const whole = el(svg, "g");
    const plate = solid(whole, "M-58-9A8 8 0 0 1-50-17H50A8 8 0 0 1 58-9V0H-58Z", FACE, SIDE, 14);
    const cone = solid(whole, "M-42-16-13-112A14 8 0 0 1 13-112L42-16Z", FACE, SIDE, 16);
    ["M-29-58H29L33-44H-33Z", "M-19-90H19L23-76H-23Z"].forEach((d) => el(cone.g, "path", { d, style: `fill:${PAPER}` }));
    return { period: 3.4, draw(p) {
      plate.place(120, 166, 0.35);
      cone.place(120, 164, 0.35);
      // 흔들림 폭이 줄수록 한 번 오가는 시간도 짧아진다
      let from = 0.5, angle = 0;
      for (const amp of [13, -9, 6, -3.5, 2, -1]) {
        const len = 0.12 * Math.sqrt(Math.abs(amp)), u = (p - from) / len;
        if (u >= 0 && u < 1) angle = amp * 4 * u * (1 - u);
        from += len;
      }
      whole.setAttribute("transform", `rotate(${f(angle)} ${angle > 0 ? 178 : 62} 166)`);
    } };
  },
};
