"use client";

import { useRef, useState } from "react";
import { CategoryIcon } from "@/components/CategoryIcon";
import { ApiError, getOpenPage, recordView, type CategoryCount, type OpenPage } from "@/lib/api";
import { openCategories, openLabel } from "@/lib/open";
import { localDate } from "@/lib/saves";
import { toast } from "@/lib/toast";
import h from "@/app/(app)/home.module.css";
import s from "./open.module.css";

/** 지금 신청할 수 있어요: 큰 아이콘, 남은 날, 제목 순서로 읽힌다. 분야를 누르면 그 분야만, 다시 누르면 모두 보인다. first는 모든 분야의 첫 쪽이다. */
export function OpenNotices({ first, categories, major }: { first: OpenPage; categories: CategoryCount[]; major?: string }) {
  const [only, setOnly] = useState<string | null>(null);
  const [loaded, setLoaded] = useState<OpenPage | null>(null); // 분야를 고르거나 더 받은 목록. null이면 first를 보인다
  const [pages, setPages] = useState(1);
  const [loading, setLoading] = useState(false);
  const latest = useRef(0); // 분야를 빠르게 바꾸면 늦게 온 앞의 응답은 버린다
  const today = localDate();
  const { rows, total } = loaded ?? first;

  async function load(category: string | null, page: number) {
    const turn = ++latest.current;
    setLoading(true);
    try {
      const next = await getOpenPage(page, category, major);
      if (turn !== latest.current) return;
      setLoaded(page === 0 ? next : { ...next, rows: [...rows, ...next.rows] });
      setPages(page + 1);
      setOnly(category);
    } catch (err) {
      if (turn === latest.current) toast(err instanceof ApiError ? err.message : "지금은 공지를 불러오지 못했어요. 잠시 뒤 다시 시도해 주세요.");
    } finally {
      if (turn === latest.current) setLoading(false);
    }
  }
  return (
    <section className={h.sec} id="open">
      <h2>지금 신청할 수 있어요</h2>
      <div className={s.kinds} data-picked={only ? "" : undefined} role="group" aria-label="분야 고르기">
        {openCategories(categories).map((c) => (
          <button key={c.code} type="button" aria-pressed={only === c.code} onClick={() => load(only === c.code ? null : c.code, 0)}>
            <CategoryIcon code={c.code} /><span>{c.label} <i>{c.count}</i></span>
          </button>
        ))}
      </div>
      {/* 분야가 바뀌면 목록을 새로 그려 줄이 다시 들어온다 */}
      <ul className={s.list} key={only ?? ""} data-picked={only ? "" : undefined}>
        {rows.map((r, i) => {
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
      {rows.length < total ? <button type="button" className={s.more} disabled={loading} onClick={() => load(only, pages)}>{total - rows.length}개 더 보기</button> : null}
    </section>
  );
}
