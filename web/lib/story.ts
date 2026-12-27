import type { AvatarCode } from "./api";
import { viewOf, type Picked } from "./crop";

/** 스토리 사진의 크기. 얹은 것의 자리와 크기는 모두 이 칸으로 센다 */
export const WIDTH = 1080, HEIGHT = 1920, STORY_RATIO = WIDTH / HEIGHT;
/** 글자가 줄을 바꾸는 폭과 줄 높이 */
export const TEXT_WIDTH = 860, LINE = 1.25;

// 글꼴의 이름, 출처, 라이선스는 public/story/fonts/OFL.txt에 있다. round는 배경 상자의 모서리다
export const FONTS = [
  { id: "basic", name: "기본", round: 0.24 },
  { id: "heavy", name: "굵은 고딕", round: 0.1 },
  { id: "serif", name: "명조", round: 0 },
  { id: "pen", name: "손글씨", round: 0.3 },
  { id: "round", name: "둥근", round: 0.4 },
  { id: "poster", name: "포스터", round: 0.06 },
  { id: "typewriter", name: "타자기", round: 0 },
  { id: "pixel", name: "픽셀", round: 0 },
  { id: "brush", name: "붓", round: 0.2 },
  { id: "deco", name: "장식", round: 0.3 },
] as const;
export type FontId = (typeof FONTS)[number]["id"];

export const COLORS = [
  [["#ffffff", "흰색"], ["#000000", "검은색"], ["#029af7", "파란색"], ["#50c33b", "초록색"], ["#ffc840", "노란색"], ["#ff8503", "주황색"], ["#ff3350", "빨간색"], ["#e40068", "진한 분홍색"], ["#b400c1", "보라색"]],
  [["#ed0014", "진한 빨간색"], ["#ed858e", "분홍색"], ["#ffd2d3", "연한 분홍색"], ["#ffdbb4", "살구색"], ["#ffc382", "연한 주황색"], ["#d28f46", "황토색"], ["#996439", "갈색"], ["#432324", "진한 갈색"], ["#1c4928", "진한 초록색"]],
  [["#262626", "회색 1"], ["#363636", "회색 2"], ["#555555", "회색 3"], ["#737373", "회색 4"], ["#999999", "회색 5"], ["#b2b2b2", "회색 6"], ["#c7c7c7", "회색 7"], ["#dbdbdb", "회색 8"], ["#efefef", "회색 9"]],
] as const;

/** 색 필터. matrix는 새 빨강, 초록, 파랑을 만드는 줄 셋이고, 한 줄은 원래의 빨강, 초록, 파랑에 곱할 값과 더할 값(0~255)이다. 앱도 같은 값을 쓴다 */
export const FILTERS: { id: string; name: string; matrix: number[] | null }[] = [
  { id: "none", name: "원본", matrix: null },
  { id: "clear", name: "선명", matrix: [1.296, -0.16, -0.016, -11.3, -0.048, 1.184, -0.016, -11.3, -0.048, -0.16, 1.328, -11.3] },
  { id: "warm", name: "따뜻", matrix: [1.148, -0.062, -0.006, 6, -0.017, 1.033, -0.006, 2, -0.015, -0.05, 0.945, 0] },
  { id: "cool", name: "시원", matrix: [0.934, -0.013, -0.001, 0, -0.004, 1.006, -0.001, 2, -0.005, -0.016, 1.12, 8] },
  { id: "faded", name: "빛바램", matrix: [0.643, 0.143, 0.014, 39.5, 0.043, 0.743, 0.014, 39.5, 0.043, 0.143, 0.614, 39.5] },
  { id: "sunset", name: "노을", matrix: [1.176, 0, 0, 4.9, 0, 0.987, 0, -6, 0, 0, 0.903, 0.5] },
  { id: "dawn", name: "새벽", matrix: [0.698, 0.118, 0.012, 13.2, 0.037, 0.816, 0.012, 13.6, 0.044, 0.147, 0.839, 29.4] },
  { id: "sepia", name: "세피아", matrix: [0.545, 0.577, 0.142, 0, 0.262, 0.765, 0.126, 0, 0.204, 0.401, 0.348, 0] },
  { id: "mono", name: "흑백", matrix: [0.213, 0.715, 0.072, 0, 0.213, 0.715, 0.072, 0, 0.213, 0.715, 0.072, 0] },
  { id: "noir", name: "진한 흑백", matrix: [0.298, 1.001, 0.101, -57, 0.298, 1.001, 0.101, -57, 0.298, 1.001, 0.101, -57] },
];

export type Placed = { /** 가운데 */ x: number; y: number; scale: number; /** 라디안 */ angle: number };
export type TextLook = { kind: "text"; text: string; /** 화면에서 바뀐 줄 그대로 */ lines: string[]; font: FontId; size: number; color: string; /** 배경: 없음, 글자색에 맞춘 상자, 글자색 상자 */ box: 0 | 1 | 2; align: "center" | "left" | "right" };
export type FrameLook = { kind: "frame"; image: HTMLCanvasElement; caption: string; at: Date };
type Look = TextLook | FrameLook
  | { kind: "emoji"; value: string }
  | { kind: "character"; code: AvatarCode; image: HTMLImageElement }
  | { kind: "time" | "date"; at: Date; style: number }
  | { kind: "photo"; image: HTMLCanvasElement; style: number };
/** 사진 위에 얹은 것 하나 */
export type Item = { id: string } & Placed & Look;
/** 눌러서 모양을 바꾸는 것의 모양 수 */
export const STYLES = 3;

export type Pen = "pen" | "arrow" | "marker" | "neon" | "eraser";
export type Stroke = { pen: Pen; color: string; size: number; points: [number, number][] };

/** 꾸민 것 모두. photo는 자른 자리에서 옮기고 키운 만큼, background가 없으면 사진의 평균 색이다 */
export type Art = { items: Item[]; strokes: Stroke[]; filter: string; background: string | null; photo: Placed };
export const CENTER: Placed = { x: WIDTH / 2, y: HEIGHT / 2, scale: 1, angle: 0 };
export const BLANK: Art = { items: [], strokes: [], filter: "none", background: null, photo: CENTER };

// 글꼴은 고를 때 받는다. 글꼴에 없는 글자는 기본 글꼴로, 이모지는 기기의 글꼴로 보인다
const family = (id: FontId) => `"story-${id}", "story-basic", system-ui, sans-serif`;
const fonts = new Map<string, Promise<unknown>>();
function load(name: string): Promise<unknown> {
  let found = fonts.get(name);
  if (!found) {
    const face = new FontFace(`story-${name}`, `url(/story/fonts/${name}.woff2)`);
    document.fonts.add(face);
    found = face.load();
    found.catch(() => { document.fonts.delete(face); fonts.delete(name); });
    fonts.set(name, found);
  }
  return found;
}
export const loadFont = (id: FontId) => Promise.all([load(id), load("basic")]);
/** 고르는 줄에 글꼴 이름을 그 글꼴로 보이는 작은 파일 */
export const loadFontNames = () => Promise.all(FONTS.map(({ id }) => load(`${id}-name`)));
export const textStyle = (id: FontId) => ({ fontFamily: family(id), lineHeight: LINE });
const fontOf = (id: FontId, size: number) => `${size}px ${family(id)}`;

/** 이 색 위에서 잘 보이는 색 */
export function contrast(color: string): string {
  const [r, g, b] = [1, 3, 5].map((at) => parseInt(color.slice(at, at + 2), 16));
  return r * 0.299 + g * 0.587 + b * 0.114 > 150 ? "#000000" : "#ffffff";
}

let ruler: CanvasRenderingContext2D | null = null;
function measure(font: string, text: string): number {
  ruler ??= document.createElement("canvas").getContext("2d")!;
  ruler.font = font;
  return ruler.measureText(text).width;
}

const FRAME = { width: 695, height: 923, edge: 44, photo: 665 };
const boxPad = (size: number) => size * 0.3;
const textWidth = ({ lines, font, size }: TextLook) => Math.max(size * 0.3, ...lines.map((line) => measure(fontOf(font, size), line.trimEnd())));
const EMOJI = 260, CHARACTER = 420, PHOTO = 560;
const dateText = (at: Date) => at.toLocaleDateString("ko-KR", { month: "long", day: "numeric", weekday: "long" });
const clockText = (at: Date) => `${at.getHours() % 12 || 12}:${String(at.getMinutes()).padStart(2, "0")}`;
const half = (at: Date) => (at.getHours() < 12 ? "오전" : "오후");

/** 얹은 것의 너비와 높이. 키우기 전이다 */
export function sizeOf(item: Look): [number, number] {
  switch (item.kind) {
    case "text": return [textWidth(item) + boxPad(item.size) * 2, item.lines.length * item.size * LINE + (item.box ? item.size * 0.2 : 0)];
    case "emoji": return [EMOJI, EMOJI];
    case "character": return [CHARACTER, CHARACTER];
    case "frame": return [FRAME.width, FRAME.height];
    case "photo": {
      const { width, height } = item.image, k = PHOTO / Math.max(width, height);
      return item.style === 1 ? [PHOTO * 0.8, PHOTO * 0.8] : [width * k, height * k];
    }
    case "time": return item.style === 2 ? [360, 360] : item.style === 1 ? [clockText(item.at).length > 4 ? 600 : 472, 190] : [measure(fontOf("basic", 200), clockText(item.at)) + 20, 220];
    case "date": return item.style === 1 ? [330, 360] : [measure(fontOf("basic", 64), dateText(item.at)) + (item.style ? 20 : 88), item.style ? 90 : 124];
  }
}

type Context = CanvasRenderingContext2D;
/** 가운데(x)에 한 줄을 쓴다. top은 줄의 위다 */
function line(ctx: Context, text: string, x: number, top: number, height: number, align: CanvasTextAlign = "center") {
  const { fontBoundingBoxAscent: up, fontBoundingBoxDescent: down } = ctx.measureText(text);
  ctx.textAlign = align;
  ctx.fillText(text, x, top + (height - up - down) / 2 + up);
}
function round(ctx: Context, x: number, y: number, w: number, h: number, r: number | number[]) {
  ctx.beginPath();
  ctx.roundRect(x, y, w, h, r);
}
function cover(ctx: Context, image: HTMLCanvasElement, x: number, y: number, w: number, h: number) {
  const k = Math.max(w / image.width, h / image.height), sw = w / k, sh = h / k;
  ctx.drawImage(image, (image.width - sw) / 2, (image.height - sh) / 2, sw, sh, x, y, w, h);
}

function drawText(ctx: Context, item: TextLook) {
  const { lines, size, align, box, color } = item, width = textWidth(item), height = size * LINE, top = (-lines.length * height) / 2;
  const font = FONTS.find((it) => it.id === item.font)!, pad = boxPad(size), r = size * font.round;
  ctx.font = fontOf(item.font, size);
  if (box) {
    // 줄마다 상자를 놓고 이웃한 줄을 잇는다. 둥근 선으로 두르면 바깥 모서리가 둥글어진다
    const spans = lines.map((text) => {
      const w = text.trim() ? ctx.measureText(text.trimEnd()).width : -1;
      return w < 0 ? null : align === "center" ? [-w / 2, w / 2] : align === "left" ? [-width / 2, w - width / 2] : [width / 2 - w, width / 2];
    });
    ctx.beginPath();
    spans.forEach((span, i) => {
      if (!span) return;
      const left = span[0] - pad + r, right = span[1] + pad - r, y = top + i * height, grow = size * 0.1, next = spans[i + 1];
      const from = i && spans[i - 1] ? y : y - grow, to = next ? y + height : y + height + grow;
      ctx.rect(left, from + r, right - left, to - from - r * 2);
      if (next) ctx.rect(Math.max(left, next[0] - pad + r), y + height / 2, Math.min(right, next[1] + pad - r) - Math.max(left, next[0] - pad + r), height);
    });
    ctx.fillStyle = ctx.strokeStyle = box === 1 ? contrast(color) : color;
    ctx.fill();
    if (r) { ctx.lineWidth = r * 2; ctx.lineJoin = "round"; ctx.stroke(); }
  }
  ctx.fillStyle = box === 2 ? contrast(color) : color;
  const x = align === "center" ? 0 : align === "left" ? -width / 2 : width / 2;
  lines.forEach((text, i) => line(ctx, text.trimEnd(), x, top + i * height, height, align));
}

function drawTime(ctx: Context, at: Date, style: number) {
  const text = clockText(at);
  if (style === 2) {
    ctx.fillStyle = "#ffffff";
    round(ctx, -180, -180, 360, 360, 180);
    ctx.fill();
    ctx.lineCap = "round";
    const hand = (turn: number, from: number, to: number, width: number, color: string) => {
      const a = turn * Math.PI * 2;
      ctx.beginPath();
      ctx.moveTo(Math.sin(a) * from, -Math.cos(a) * from);
      ctx.lineTo(Math.sin(a) * to, -Math.cos(a) * to);
      ctx.lineWidth = width;
      ctx.strokeStyle = color;
      ctx.stroke();
    };
    for (let i = 0; i < 12; i++) hand(i / 12, i % 3 ? 154 : 142, 160, i % 3 ? 4 : 8, "#0c1014");
    hand((at.getHours() % 12) / 12 + at.getMinutes() / 720, 0, 86, 16, "#0c1014");
    hand(at.getMinutes() / 60, 0, 126, 10, "#c3002f");
    return;
  }
  if (style === 0) {
    ctx.font = fontOf("basic", 200);
    ctx.fillStyle = "#ffffff";
    return line(ctx, text, 0, -110, 220);
  }
  const width = sizeOf({ kind: "time", at, style })[0];
  let x = -width / 2;
  ctx.fillStyle = "rgb(38 38 38 / .8)";
  round(ctx, x, -95, 88, 190, 20);
  ctx.fill();
  ctx.fillStyle = "#ffffff";
  ctx.font = fontOf("basic", 34);
  line(ctx, half(at), x + 44, 40, 40);
  x += 96;
  ctx.font = fontOf("basic", 140);
  for (const digit of text.replace(":", "")) {
    ctx.fillStyle = "rgb(38 38 38 / .8)";
    round(ctx, x, -95, 120, 190, 20);
    ctx.fill();
    ctx.fillStyle = "#ffffff";
    line(ctx, digit, x + 60, -95, 190);
    x += 128;
  }
}

function drawDate(ctx: Context, at: Date, style: number) {
  if (style === 1) {
    ctx.fillStyle = "#ffffff";
    round(ctx, -165, -180, 330, 360, 36);
    ctx.fill();
    ctx.fillStyle = "#c3002f";
    round(ctx, -165, -180, 330, 96, [36, 36, 0, 0]);
    ctx.fill();
    ctx.fillStyle = "#ffffff";
    ctx.font = fontOf("basic", 52);
    line(ctx, `${at.getMonth() + 1}월`, 0, -180, 96);
    ctx.fillStyle = "#0c1014";
    ctx.font = fontOf("basic", 160);
    line(ctx, String(at.getDate()), 0, -78, 180);
    ctx.font = fontOf("basic", 40);
    return line(ctx, at.toLocaleDateString("ko-KR", { weekday: "long" }), 0, 100, 56);
  }
  const [width] = sizeOf({ kind: "date", at, style });
  if (style === 0) {
    ctx.fillStyle = "#ffffff";
    round(ctx, -width / 2, -62, width, 124, 30);
    ctx.fill();
  }
  ctx.fillStyle = style ? "#ffffff" : "#0c1014";
  ctx.font = fontOf("basic", 64);
  line(ctx, dateText(at), 0, -62, 124);
}

function drawItem(ctx: Context, item: Item) {
  ctx.save();
  ctx.translate(item.x, item.y);
  ctx.rotate(item.angle);
  ctx.scale(item.scale, item.scale);
  const [w, h] = sizeOf(item);
  switch (item.kind) {
    case "text": drawText(ctx, item); break;
    // 이모지는 글자마다 자리가 달라 실제로 그려지는 상자의 가운데를 맞춘다
    case "emoji": {
      ctx.font = `${EMOJI * 0.84}px system-ui, sans-serif`;
      ctx.textAlign = "left";
      const { actualBoundingBoxLeft: l, actualBoundingBoxRight: r, actualBoundingBoxAscent: up, actualBoundingBoxDescent: down } = ctx.measureText(item.value);
      ctx.fillStyle = "#000000";
      ctx.fillText(item.value, (l - r) / 2, (up - down) / 2);
      break;
    }
    case "character": ctx.drawImage(item.image, -w / 2, -h / 2, w, h); break;
    case "time": drawTime(ctx, item.at, item.style); break;
    case "date": drawDate(ctx, item.at, item.style); break;
    case "photo":
      round(ctx, -w / 2, -h / 2, w, h, item.style === 1 ? w / 2 : item.style === 0 ? 36 : 0);
      ctx.clip();
      cover(ctx, item.image, -w / 2, -h / 2, w, h);
      break;
    case "frame": {
      const { edge, photo } = FRAME;
      ctx.fillStyle = "#ffffff";
      ctx.fillRect(-w / 2, -h / 2, w, h);
      cover(ctx, item.image, -w / 2 + edge, -h / 2 + edge, w - edge * 2, photo);
      ctx.fillStyle = "#0c1014";
      ctx.font = fontOf("basic", CAPTION.size);
      line(ctx, item.caption, -w / 2 + edge, -h / 2 + CAPTION.top, CAPTION.size * LINE, "left");
      ctx.fillStyle = "#6a717a";
      ctx.font = fontOf("basic", 33);
      line(ctx, `${dateText(item.at).replace(/ \S+$/, "")} · ${half(item.at)} ${clockText(item.at)}`, -w / 2 + edge, -h / 2 + 838, 44, "left");
    }
  }
  ctx.restore();
}
/** 프레임 안에서 글을 쓰는 자리. top은 프레임의 위에서 잰다 */
export const CAPTION = { top: 748, size: 44, left: FRAME.edge, width: FRAME.width - FRAME.edge * 2, max: 13 };

function drawStroke(ctx: Context, { pen, color, size, points }: Stroke) {
  const [first] = points, last = points[points.length - 1];
  ctx.save();
  ctx.lineCap = pen === "marker" ? "butt" : "round";
  ctx.lineJoin = "round";
  ctx.lineWidth = size;
  ctx.strokeStyle = color;
  ctx.beginPath();
  ctx.moveTo(...first);
  // 점 사이의 가운데를 이어 부드럽게 한다
  for (let i = 1; i < points.length - 1; i++) ctx.quadraticCurveTo(...points[i], (points[i][0] + points[i + 1][0]) / 2, (points[i][1] + points[i + 1][1]) / 2);
  ctx.lineTo(last[0] + (points.length === 1 ? (pen === "marker" ? size : 0.1) : 0), last[1]);
  if (pen === "arrow" && points.length > 1) {
    const back = points.findLast(([x, y]) => Math.hypot(last[0] - x, last[1] - y) > size * 2) ?? first, a = Math.atan2(last[1] - back[1], last[0] - back[0]), head = size * 2 + 40;
    ctx.moveTo(last[0] - Math.cos(a - 0.75) * head, last[1] - Math.sin(a - 0.75) * head);
    ctx.lineTo(...last);
    ctx.lineTo(last[0] - Math.cos(a + 0.75) * head, last[1] - Math.sin(a + 0.75) * head);
  }
  if (pen === "eraser") { ctx.globalCompositeOperation = "destination-out"; ctx.lineWidth = size * 1.6; }
  if (pen === "marker") { ctx.globalAlpha = 0.5; ctx.lineWidth = size * 1.4; }
  if (pen === "neon") { ctx.shadowColor = color; ctx.shadowBlur = size * 1.6; }
  ctx.stroke();
  if (pen === "neon") { ctx.stroke(); ctx.shadowBlur = 0; ctx.strokeStyle = "#ffffff"; ctx.lineWidth = size * 0.5; ctx.stroke(); }
  ctx.restore();
}

const blank = (width: number, height: number) => Object.assign(document.createElement("canvas"), { width, height });
// 끝난 획은 한 번만 그려 두고, 그리는 중인 획만 다시 그린다
let settled: { canvas: HTMLCanvasElement; top: HTMLCanvasElement; strokes: Stroke[] } | null = null;
function strokeLayer(strokes: Stroke[], live: Stroke | null): HTMLCanvasElement {
  settled ??= { canvas: blank(WIDTH, HEIGHT), top: blank(WIDTH, HEIGHT), strokes: [] };
  const ctx = settled.canvas.getContext("2d")!;
  if (settled.strokes.some((it, i) => it !== strokes[i])) { ctx.clearRect(0, 0, WIDTH, HEIGHT); settled.strokes = []; }
  strokes.slice(settled.strokes.length).forEach((it) => drawStroke(ctx, it));
  settled.strokes = strokes;
  if (!live) return settled.canvas;
  const over = settled.top.getContext("2d")!;
  over.clearRect(0, 0, WIDTH, HEIGHT);
  over.drawImage(settled.canvas, 0, 0);
  drawStroke(over, live);
  return settled.top;
}

/** 긴 변이 edge를 넘지 않게 옮겨 그린다. 새로 그린 사진이라 위치 정보가 남지 않는다 */
export function shrink(image: HTMLImageElement, edge: number): HTMLCanvasElement {
  const k = Math.min(1, edge / Math.max(image.naturalWidth, image.naturalHeight)), canvas = blank(Math.round(image.naturalWidth * k), Math.round(image.naturalHeight * k)), ctx = canvas.getContext("2d")!;
  ctx.imageSmoothingQuality = "high";
  ctx.drawImage(image, 0, 0, canvas.width, canvas.height);
  return canvas;
}
/** 색 필터를 입힌다. iPhone의 Safari는 canvas의 filter가 없어 픽셀을 직접 바꾼다 */
export function tint(canvas: HTMLCanvasElement, filter: string): HTMLCanvasElement {
  const m = FILTERS.find((it) => it.id === filter)?.matrix;
  if (!m) return canvas;
  const ctx = canvas.getContext("2d")!, pixels = ctx.getImageData(0, 0, canvas.width, canvas.height), { data } = pixels;
  for (let i = 0; i < data.length; i += 4) {
    const r = data[i], g = data[i + 1], b = data[i + 2];
    data[i] = m[0] * r + m[1] * g + m[2] * b + m[3];
    data[i + 1] = m[4] * r + m[5] * g + m[6] * b + m[7];
    data[i + 2] = m[8] * r + m[9] * g + m[10] * b + m[11];
  }
  ctx.putImageData(pixels, 0, 0);
  return canvas;
}
const PHOTO_EDGE = 2560;
let tinted: { image: HTMLImageElement; filter: string; canvas: HTMLCanvasElement; color: string } | null = null;
function photoLayer(image: HTMLImageElement, filter: string) {
  if (tinted?.image !== image || tinted.filter !== filter) {
    const canvas = tint(shrink(image, PHOTO_EDGE), filter), dot = blank(1, 1).getContext("2d")!;
    dot.imageSmoothingQuality = "high";
    dot.drawImage(canvas, 0, 0, 1, 1);
    tinted = { image, filter, canvas, color: `rgb(${dot.getImageData(0, 0, 1, 1).data.slice(0, 3).join()})` };
  }
  return tinted;
}

export type Extra = { /** 그리는 중인 획 */ live?: Stroke | null; /** 지금 고치는 것. 나머지를 어둡게 하고 맨 위에 그린다 */ draft?: Item | null };
/** 화면과 올릴 사진을 똑같이 그린다 */
export function draw(ctx: Context, picked: Picked, art: Art, { live = null, draft = null }: Extra = {}) {
  const { canvas: photo, color } = photoLayer(picked.image, art.filter), view = viewOf(picked, STORY_RATIO), { x, y, scale, angle } = art.photo;
  ctx.fillStyle = art.background ?? color;
  ctx.fillRect(0, 0, WIDTH, HEIGHT);
  ctx.save();
  ctx.imageSmoothingQuality = "high";
  ctx.translate(x, y);
  ctx.rotate(angle);
  ctx.scale(scale, scale);
  const w = WIDTH / view.width, h = HEIGHT / view.height;
  ctx.drawImage(photo, -view.x * w, -view.y * h, w, h);
  ctx.restore();
  if (art.strokes.length || live) ctx.drawImage(strokeLayer(art.strokes, live), 0, 0);
  art.items.forEach((it) => { if (it.id !== draft?.id) drawItem(ctx, it); });
  if (!draft) return;
  ctx.fillStyle = "rgb(0 0 0 / .6)";
  ctx.fillRect(0, 0, WIDTH, HEIGHT);
  drawItem(ctx, draft);
}

/** 꾸민 것을 사진 한 장으로 합친다. 쓴 글꼴을 모두 받은 뒤에 그린다 */
export async function compose(picked: Picked, art: Art): Promise<Blob> {
  // 받지 못한 글꼴은 화면에서도 기기의 글꼴로 보이므로 그대로 그린다
  await Promise.allSettled(art.items.map((it) => loadFont(it.kind === "text" ? it.font : "basic")));
  const canvas = blank(WIDTH, HEIGHT);
  draw(canvas.getContext("2d")!, picked, art);
  const blob = await new Promise<Blob | null>((done) => canvas.toBlob(done, "image/jpeg", 0.9));
  if (!blob) throw new Error("사진을 준비하지 못했어요. 다른 사진을 골라 주세요.");
  return blob;
}

/** 화면에서 바뀐 줄을 그대로 읽는다. 문단마다 칸이 하나 있다 */
export function linesOf(paragraphs: HTMLElement): string[] {
  const range = document.createRange(), lines: string[] = [];
  for (const el of paragraphs.children) {
    const node = el.firstChild, text = el.textContent;
    if (!(node instanceof Text) || !text) { lines.push(""); continue; }
    let top: number | null = null;
    lines.push("");
    for (const { segment, index } of new Intl.Segmenter("ko", { granularity: "grapheme" }).segment(text)) {
      range.setStart(node, index);
      range.setEnd(node, index + segment.length);
      const rect = range.getClientRects()[0];
      if (rect && top !== null && rect.top > top + rect.height / 2) lines.push("");
      if (rect) top = rect.top;
      lines[lines.length - 1] += segment;
    }
  }
  return lines;
}
