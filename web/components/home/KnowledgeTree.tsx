"use client";

import { useRouter } from "next/navigation";
import { useEffect, useState } from "react";
import type { KnowledgeGroup } from "@/lib/api";
import { interestIcon } from "@/lib/interests";
import s from "./knowledge.module.css";

export type Hot = { group: string; leaf?: string; say: string } | null;
// ponytail: 분야 4개, 분야마다 공지 3개까지만 그린다. 더 많아졌을 때의 모양은 정해지지 않았다(설계 2의 11절)
const ANGLES = [-140, -40, 40, 140], MAX_LEAVES = 3;
const rad = (deg: number) => (deg * Math.PI) / 180, n = (v: number) => v.toFixed(1);

/** 내 브레인 그래프: 나 → 관심 분야 → 공지. 점은 공지 상세로, 분야는 분야 모아 보기로 간다. when은 점마다의 "2시간 전에 저장했어요". */
export function KnowledgeTree({ groups, fresh, when, hot, onHot }: { groups: KnowledgeGroup[]; fresh: Set<string>; when: (id: string) => string; hot: Hot; onHot: (hot: Hot) => void }) {
  const router = useRouter();
  // 좁은 화면에서는 그림을 줄이고 점의 이름을 뺀다(아래 목록과 안내 줄에 이름이 나온다)
  const [small, setSmall] = useState(false);
  useEffect(() => {
    const q = matchMedia("(max-width: 520px)"), sync = () => setSmall(q.matches);
    sync(); q.addEventListener("change", sync);
    return () => q.removeEventListener("change", sync);
  }, []);
  const W = small ? 340 : 640, H = small ? 380 : 390, cx = W / 2, cy = H / 2, R1 = small ? 80 : 95, R2 = small ? 58 : 92;
  const dim = (group: string) => (hot && hot.group !== group ? s.dim : "");
  const go = (href: string) => ({ tabIndex: 0, role: "link", onClick: () => router.push(href), onKeyDown: (e: React.KeyboardEvent) => { if (e.key === "Enter") router.push(href); } });
  return (
    <svg className={s.tree} viewBox={`0 0 ${W} ${H}`} role="group" aria-label="내 브레인 그래프" onPointerLeave={() => onHot(null)}>
      {groups.slice(0, ANGLES.length).map((g, i) => {
        const a = ANGLES[i], x = cx + R1 * Math.cos(rad(a)), y = cy + R1 * Math.sin(rad(a)), leaves = g.notices.slice(0, MAX_LEAVES), ty = a < 0 ? y - 28 : y + 38;
        const say = `${g.label} · ${g.chosen ? "내가 고른 관심 분야예요" : "고르지 않았지만 자주 열어 봤어요"}`, known = interestIcon(g.code) !== undefined;
        return (
          <g key={g.code}>
            <path className={`${s.line} ${g.chosen ? "" : s.dash} ${dim(g.code)}`} pathLength={1} d={`M${cx} ${cy}L${n(x)} ${n(y)}`} />
            {leaves.map((leaf, j) => {
              const b = (a < 0 ? a : a > 90 ? a + 25 : a - 25) + (j - (leaves.length - 1) / 2) * 38, lx = x + R2 * Math.cos(rad(b)), ly = y + R2 * Math.sin(rad(b)), right = lx > cx, at = when(leaf.id);
              const point = () => onHot({ group: g.code, leaf: leaf.id, say: `${leaf.short} · ${at}` });
              return (
                <g key={leaf.id}>
                  <path className={`${s.line} ${dim(g.code)}`} pathLength={1} d={`M${n(x)} ${n(y)}L${n(lx)} ${n(ly)}`} />
                  <g className={`${s.leaf} ${dim(g.code)}`} data-leaf={leaf.id} data-hot={hot?.leaf === leaf.id ? "" : undefined} aria-label={`${leaf.short}, ${at}`} onPointerEnter={point} onFocus={point} {...go(`/notices/${leaf.id}`)}>
                    {fresh.has(leaf.id) ? <circle className={s.new} cx={n(lx)} cy={n(ly)} r={11} /> : null}
                    <circle className={s.hit} cx={n(lx)} cy={n(ly)} r={16} />
                    <circle className={s.dot} data-k={leaf.kind} cx={n(lx)} cy={n(ly)} r={6} />
                    {small ? null : <text x={n(lx + (right ? 20 : -20))} y={n(ly + 4.5)} textAnchor={right ? "start" : "end"}>{leaf.short}</text>}
                  </g>
                </g>
              );
            })}
            <g className={`${s.cat} ${dim(g.code)}`} data-cat={g.code} data-on={g.chosen ? "" : undefined} aria-label={`${g.label} 모아 보기`} onPointerEnter={() => onHot({ group: g.code, say })} onFocus={() => onHot({ group: g.code, say })} {...go(`/interests/${g.code}`)}>
              {/* 아이콘과 이름 사이의 빈 곳을 눌러도 눌리게 */}
              <rect className={s.hit} x={n(x - 52)} y={n(Math.min(y, ty) - 22)} width={104} height={n(Math.abs(ty - y) + (g.chosen ? 48 : 64))} />
              <circle className={s.bg} cx={n(x)} cy={n(y)} r={21} />
              {/* 중첩 svg에 바로 scale을 걸면 확대 기준점이 어긋나 아이콘이 옆으로 밀려서 g로 감싼다 */}
              {known ? <g className="gi"><image href={`/icons/category/${g.code.toLowerCase()}.svg`} x={n(x - 15)} y={n(y - 15)} width={30} height={30} /></g> : null}
              <text x={n(x)} y={n(ty)} textAnchor="middle">{g.label}</text>
              {g.chosen ? null : <text className={s.sub} x={n(x)} y={n(ty + 17)} textAnchor="middle">자주 열어 봤어요</text>}
            </g>
          </g>
        );
      })}
      <g className={s.me}><circle cx={cx} cy={cy} r={24} /><text x={cx} y={cy + 5.5} textAnchor="middle">나</text></g>
    </svg>
  );
}
