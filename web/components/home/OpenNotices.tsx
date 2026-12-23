"use client";

import { useState } from "react";
import { CategoryIcon } from "@/components/CategoryIcon";
import { recordView, type OpenNotice } from "@/lib/api";
import { openCategories, openLabel } from "@/lib/open";
import { localDate } from "@/lib/saves";
import h from "@/app/(app)/home.module.css";
import s from "./open.module.css";

const FIRST = 6;

/** 지금 신청할 수 있어요: 큰 아이콘, 남은 날, 제목 순서로 읽힌다. 분야를 누르면 그 분야만, 다시 누르면 모두 보인다. rows는 openNow로 고른 것이다. */
export function OpenNotices({ rows }: { rows: OpenNotice[] }) {
  const [only, setOnly] = useState<string | null>(null);
  const [all, setAll] = useState(false);
  const today = localDate();
  const shown = only ? rows.filter((r) => r.category === only) : all ? rows : rows.slice(0, FIRST);
  return (
    <section className={h.sec} id="open">
      <h2>지금 신청할 수 있어요</h2>
      <div className={s.kinds} data-picked={only ? "" : undefined} role="group" aria-label="분야 고르기">
        {openCategories(rows).map((c) => (
          <button key={c.code} type="button" aria-pressed={only === c.code} onClick={() => setOnly(only === c.code ? null : c.code)}>
            <CategoryIcon code={c.code} /><span>{c.label} <i>{c.count}</i></span>
          </button>
        ))}
      </div>
      {/* 분야가 바뀌면 목록을 새로 그려 줄이 다시 들어온다 */}
      <ul className={s.list} key={only ?? ""} data-picked={only ? "" : undefined}>
        {shown.map((r, i) => {
          const left = openLabel(r.applyEnd, today);
          return (
            <li key={r.id} style={{ animationDelay: `${Math.min(i, 8) * 45}ms` }}>
              <a href={r.url} target="_blank" rel="noopener noreferrer" onClick={() => recordView(r.id)}>
                <CategoryIcon code={r.category} />
                <span><b data-tone={left.tone}>{left.text}</b><strong>{r.title}</strong><small>{r.source}{r.mileage ? ` · 마일리지 ${r.mileage}` : ""}</small></span>
              </a>
            </li>
          );
        })}
      </ul>
      {!only && !all && rows.length > FIRST ? <button type="button" className={s.more} onClick={() => setAll(true)}>{rows.length - FIRST}개 더 보기</button> : null}
    </section>
  );
}
