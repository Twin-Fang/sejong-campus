// 내 지식 화면의 묶음과 자리. 묶음은 내 활동과 공지 상세에서 만들고, 자리는 화면 픽셀로 잡는다.
import type { KnowledgeGroup, KnowledgeNotice, NoticeDetail } from "./api";
import { daysLeft, fillLabel } from "./notice";

export type Lens = "interest" | "fit" | "docs" | "due";
export const LENSES: { code: Lens; label: string }[] = [{ code: "interest", label: "관심" }, { code: "fit", label: "지원 자격" }, { code: "docs", label: "낼 서류" }, { code: "due", label: "마감" }];
export type Shape = "net" | "col";

export type Leaf = KnowledgeNotice & { category: string; fresh: boolean };
export type Need = "gpa" | "language";
export type Hub = {
  id: string; label: string; icon: string; ids: string[];
  /** 크림슨 아이콘 */ on?: boolean; /** 점선 */ dash?: boolean; sub?: string; need?: Need;
};

/** 여러 곳에 함께 낼 수 있는 서류. 공지마다 따로 쓰는 신청서는 여기에 넣지 않는다. */
const REUSABLE = ["성적증명서", "재학증명서", "가족관계증명서", "이력서", "자기소개서", "포트폴리오", "통장 사본", "어학 성적"];
export const reusableOf = (submissions: string[]) => REUSABLE.filter((name) => submissions.some((s) => s.replaceAll(" ", "").includes(name.replaceAll(" ", ""))));

const HUB_ICON = {
  yes: "M5 12.5l4.5 4.5L19 7.5", no: "M7 7l10 10M17 7L7 17", unknown: "M9 9.2a3 3 0 1 1 4.3 2.7c-.8.4-1.3 1-1.3 1.9M12 17.6v.1",
  doc: "M7 3h7l4 4v14H7zM14 3v4h4M10 12h5M10 16h5", clock: "M12 4a8 8 0 1 0 0 16 8 8 0 0 0 0-16zM12 7.5V12l3 2",
};

export const leavesOf = (groups: KnowledgeGroup[], seen: string | null): Leaf[] =>
  groups.flatMap((g) => g.notices.map((n) => ({ ...n, category: g.code, fresh: seen === null || n.at > seen })));
export const isClosed = (leaf: Leaf, today: string, detail?: NoticeDetail) =>
  (leaf.applyEnd !== null && daysLeft(leaf.applyEnd, today) < 0) || (detail !== undefined && (detail.status !== "CURRENT" || detail.applyState === "CLOSED"));
export const dueText = (applyEnd: string | null, today: string) => {
  if (applyEnd === null) return "원문 확인";
  const left = daysLeft(applyEnd, today);
  return left < 0 ? "마감됐어요" : left === 0 ? "오늘까지" : `${left}일 남음`;
};

/** 지원 자격 묶음: 공지 상세의 판정 문구와 같은 기준으로, 내가 값을 넣으면 풀리는 공지를 따로 모은다. */
export function fitKeys(n: NoticeDetail): ("yes" | "no" | "check" | Need)[] {
  if (n.verdict === "ELIGIBLE") return ["yes"];
  if (n.verdict === "NOT_ELIGIBLE") return ["no"];
  const fills = new Set(n.eligibility.filter((g) => g.verdict !== "NOT_ELIGIBLE").flatMap((g) => g.conditions).map(fillLabel));
  const needs: Need[] = [...(fills.has("평점 넣기") ? ["gpa" as const] : []), ...(fills.has("어학 점수 넣기") ? ["language" as const] : [])];
  return needs.length ? needs : ["check"];
}

type Category = { code: string; label: string; chosen: boolean; icon: string };
export function hubsOf(lens: Lens, leaves: Leaf[], details: ReadonlyMap<string, NoticeDetail>, categories: Category[], today: string): Hub[] {
  const ids = (rows: Leaf[]) => rows.map((r) => r.id);
  if (lens === "interest") {
    return categories.map((c) => ({
      id: `cat-${c.code}`, label: c.label, icon: c.icon, ids: ids(leaves.filter((l) => l.category === c.code)),
      on: c.chosen, dash: !c.chosen, sub: c.chosen ? undefined : "자주 열어 봤어요",
    }));
  }
  const live = leaves.filter((l) => !isClosed(l, today, details.get(l.id)));
  let hubs: Hub[];
  if (lens === "due") {
    const group = (id: string, label: string, keep: (left: number | null) => boolean, on = false): Hub =>
      ({ id, label, icon: HUB_ICON.clock, on, ids: ids(live.filter((l) => keep(l.applyEnd === null ? null : daysLeft(l.applyEnd, today)))) });
    hubs = [
      group("due-today", "오늘", (d) => d === 0, true), group("due-week", "7일 안", (d) => d !== null && d > 0 && d <= 7, true),
      group("due-later", "그 뒤", (d) => d !== null && d > 7), group("due-unknown", "마감일은 원문에", (d) => d === null),
    ];
  } else if (lens === "fit") {
    const by = (key: string) => ids(live.filter((l) => { const d = details.get(l.id); return d !== undefined && fitKeys(d).includes(key as Need); }));
    hubs = [
      { id: "fit-yes", label: "지원할 수 있어요", icon: HUB_ICON.yes, on: true, ids: by("yes") },
      { id: "fit-gpa", label: "평점 넣기", icon: HUB_ICON.unknown, dash: true, need: "gpa", ids: by("gpa") },
      { id: "fit-language", label: "어학 점수 넣기", icon: HUB_ICON.unknown, dash: true, need: "language", ids: by("language") },
      { id: "fit-check", label: "원문에서 확인", icon: HUB_ICON.unknown, ids: by("check") },
      { id: "fit-no", label: "대상이 아니에요", icon: HUB_ICON.no, ids: by("no") },
    ];
  } else {
    const docs = new Map(live.map((l) => [l.id, reusableOf(details.get(l.id)?.submissions ?? [])]));
    const shared: Hub[] = REUSABLE.map((name) => {
      const found = ids(live.filter((l) => docs.get(l.id)!.includes(name)));
      return { id: `doc-${name}`, label: name, icon: HUB_ICON.doc, on: true, sub: found.length > 1 ? "함께 써요" : undefined, ids: found };
    }).filter((h) => h.ids.length > 0);
    const rest = live.filter((l) => !shared.some((h) => h.ids.includes(l.id)));
    const listed = rest.filter((l) => (details.get(l.id)?.submissions.length ?? 0) > 0);
    hubs = [
      ...shared,
      { id: "doc-own", label: "따로 내는 서류", icon: HUB_ICON.doc, ids: ids(listed) },
      { id: "doc-none", label: "서류 안내 없음", icon: HUB_ICON.doc, ids: ids(rest.filter((l) => !listed.includes(l))) },
    ];
  }
  return hubs.filter((h) => h.ids.length > 0);
}

/* 자리 잡기. 점과 이름의 실제 크기(box)를 받아 겹치지 않게 놓는다. 나는 "me"다. */
export type Point = { x: number; y: number };
export type Box = { l: number; r: number; t: number; b: number };
export type Area = { x: number; y: number; w: number; h: number };
type Positions = Record<string, Point>;
export type LayoutInput = { hubs: Hub[]; leafIds: string[]; box: Record<string, Box>; area: Area; zoom: number };

const rad = (deg: number) => (deg * Math.PI) / 180;

function spread(pos: Positions, box: Record<string, Box>, area: Area) {
  const ids = Object.keys(pos);
  for (let pass = 0; pass < 400; pass++) {
    let moved = false;
    for (let i = 0; i < ids.length; i++) for (let j = i + 1; j < ids.length; j++) {
      const a = ids[i], b = ids[j], A = pos[a], B = pos[b], p = box[a], q = box[b];
      const ox = Math.min(A.x + p.r, B.x + q.r) - Math.max(A.x + p.l, B.x + q.l);
      const oy = Math.min(A.y + p.b, B.y + q.b) - Math.max(A.y + p.t, B.y + q.t);
      if (ox <= 0 || oy <= 0) continue;
      moved = true;
      const k = ox < oy ? "x" : "y", d = Math.min(ox, oy) + 0.5;
      const mid = (P: Point, x: Box) => P[k] + (k === "x" ? x.l + x.r : x.t + x.b) / 2;
      const dir = mid(A, p) <= mid(B, q) ? -1 : 1, share = a === "me" ? 0 : b === "me" ? 1 : 0.5;
      A[k] += dir * d * share;
      B[k] -= dir * d * (1 - share);
    }
    // 앞쪽 반복에서는 화면 안에 붙들고, 뒤에서는 겹침을 푸는 것이 먼저다
    if (pass < 200) for (const id of ids) {
      if (id === "me") continue;
      const P = pos[id], x = box[id];
      const cx = Math.min(Math.max(P.x, area.x - x.l), area.x + area.w - x.r), cy = Math.min(Math.max(P.y, area.y - x.t), area.y + area.h - x.b);
      if (Math.abs(cx - P.x) + Math.abs(cy - P.y) > 0.5) { P.x = cx; P.y = cy; moved = true; }
    }
    if (!moved) break;
  }
}

/** 그물: 나를 가운데 두고 묶음은 안쪽 타원, 공지는 바깥 타원에 놓는다. */
function net({ hubs, leafIds, box, area, zoom }: LayoutInput): Positions {
  const cx = area.x + area.w / 2, cy = area.y + area.h / 2, tall = Math.max(area.h, 360);
  const [hx, hy, ox, oy] = [area.w * 0.25, tall * 0.25, area.w * 0.42, tall * 0.43];
  const at = (rx: number, ry: number, deg: number) => ({ x: cx + rx * zoom * Math.cos(rad(deg)), y: cy + ry * zoom * Math.sin(rad(deg)) });
  const pos: Positions = { me: { x: cx, y: cy } };
  const only = (id: string) => hubs.filter((h) => h.ids.includes(id)).length === 1;
  const weight = hubs.map((h) => h.ids.filter(only).length + 1.4), total = weight.reduce((a, b) => a + b, 0);
  const angle: Record<string, number> = {};
  let start = area.w < area.h ? -90 - (180 * (weight[0] ?? 0)) / total : -180;
  hubs.forEach((h, i) => {
    const span = (360 * weight[i]) / total;
    angle[h.id] = start + span / 2;
    pos[h.id] = at(hx, hy, angle[h.id]);
    const own = h.ids.filter(only);
    own.forEach((id, j) => {
      const k = own.length > 2 && j % 2 ? 0.78 : 1;
      pos[id] = at(ox * k, oy * k, start + (span * (j + 0.5)) / own.length);
    });
    start += span;
  });
  // 두 묶음에 걸친 공지는 두 각의 가운데에 둔다. 마주 보면 가운데 각이 없으니 아래로 내린다
  for (const id of leafIds.filter((x) => !pos[x])) {
    const mine = hubs.filter((h) => h.ids.includes(id));
    const x = mine.reduce((a, h) => a + Math.cos(rad(angle[h.id])), 0), y = mine.reduce((a, h) => a + Math.sin(rad(angle[h.id])), 0);
    pos[id] = at(ox * 0.72, oy * 0.9, Math.hypot(x, y) < 0.2 ? 90 : (Math.atan2(y, x) * 180) / Math.PI);
  }
  spread(pos, box, area);
  return pos;
}

/** 갈래: 나 → 묶음 → 공지 세 줄. 가로는 가장 긴 이름에 맞추고 세로는 위에서부터 겹치지 않게 쌓는다. */
function col({ hubs, leafIds, box, area, zoom }: LayoutInput): Positions {
  const half = Math.max(30, ...hubs.map((h) => box[h.id].r)), label = Math.max(20, ...leafIds.map((id) => box[id].r));
  const extra = Math.max(0, Math.min(180, (area.w - (58 + half * 2 + 8 + label)) / 2)) * zoom;
  const meX = 30, hubX = meX + 28 + half + extra, leafX = hubX + half + 8 + extra;
  const row = Math.max(26, Math.min(44, area.h / Math.max(leafIds.length, 1))) * zoom;
  const pos: Positions = {};
  // 묶음 순서대로 공지를 놓아야 선이 엇갈리지 않는다
  const ordered = [...new Set([...hubs.flatMap((h) => h.ids), ...leafIds])].filter((id) => leafIds.includes(id));
  ordered.forEach((id, i) => { pos[id] = { x: leafX, y: i * row }; });
  let prev: string | null = null;
  const wanted = hubs.map((h, i) => ({ id: h.id, y: h.ids.length ? h.ids.reduce((a, id) => a + pos[id].y, 0) / h.ids.length : i * 96 }));
  for (const m of wanted.sort((a, b) => a.y - b.y)) {
    pos[m.id] = { x: hubX, y: prev ? Math.max(m.y, pos[prev].y + box[prev].b - box[m.id].t) : m.y };
    prev = m.id;
  }
  pos.me = { x: meX, y: hubs.reduce((a, h) => a + pos[h.id].y, 0) / (hubs.length || 1) };
  const ids = Object.keys(pos);
  const top = Math.min(...ids.map((id) => pos[id].y + box[id].t)), bottom = Math.max(...ids.map((id) => pos[id].y + box[id].b));
  const dx = area.x + Math.max(0, (area.w - (leafX + label)) / 2);
  // 화면보다 길면 위에서부터 보이고 끌어서 내려 본다
  const dy = area.y - top + Math.max(0, (area.h - (bottom - top)) / 2);
  for (const id of ids) { pos[id].x += dx; pos[id].y += dy; }
  return pos;
}

export const layout = (shape: Shape, input: LayoutInput) => (shape === "col" ? col(input) : net(input));
