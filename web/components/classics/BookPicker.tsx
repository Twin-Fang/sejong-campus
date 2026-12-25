"use client";

import { useEffect, useRef } from "react";
import a from "@/app/(app)/account.module.css";
import { Button } from "@/components/Button";
import c from "@/components/classroom/classroom.module.css";
import type { useSchool } from "@/components/classroom/useSchool";
import { Icon } from "@/components/Icon";
import { Skeleton, THREE } from "@/components/Skeleton";
import { SectionFailed } from "@/components/state/AppStates";
import { StepBar } from "@/components/StepBar";
import type { ClassicArea, ClassicBook } from "@/lib/api";
import { AREA_LABELS, bookNote, byTitle, isPickable, leftOf, searchBooks } from "@/lib/classics";
import s from "./classics.module.css";

type Props = {
  areas: ClassicArea[]; books: ReturnType<typeof useSchool<ClassicBook[]>>;
  area: string | undefined; onArea: (name: string) => void; query: string; onQuery: (query: string) => void;
  picked: ClassicBook | null; onPick: (book: ClassicBook | null) => void; onBack: () => void; onNext: () => void;
};

/** 책 고르기. 영역마다 10~36권이라 덜 채운 영역부터 보이고, 검색은 모든 영역에서 찾는다. */
export function BookPicker({ areas, books, area, onArea, query, onQuery, picked, onPick, onBack, onNext }: Props) {
  const tools = useRef<HTMLDivElement>(null), list = useRef<HTMLDivElement>(null), searching = query.trim() !== "";
  // 뒤로 돌아왔을 때 고른 책이 보이게 한다
  useEffect(() => { list.current?.querySelector('[aria-pressed="true"]')?.scrollIntoView({ block: "center" }); }, []);
  // 목록이 바뀌면 검색창이 위에 붙은 자리에서 목록의 처음을 보인다
  const toListTop = () => {
    const top = tools.current?.parentElement?.offsetTop ?? 0, bar = tools.current ? parseFloat(getComputedStyle(tools.current).top) : 0;
    if (scrollY > top - bar) scrollTo(0, top - bar);
  };
  const all = books.data ?? [], current = areas.find((it) => it.name === area);
  const inArea = all.filter((b) => b.area === area).sort(byTitle);
  const retry = inArea.filter((b) => b.state === "RETRY"), fresh = inArea.filter((b) => b.state === "NEW"), blocked = inArea.filter((b) => !isPickable(b));
  const found = searchBooks(all, query);
  const rows = (items: ClassicBook[], withArea = false) => (
    <ul>{items.map((b) => {
      const on = picked?.code === b.code;
      return (
        <li key={b.code}>
          <button type="button" className={s.book} aria-pressed={on} disabled={!isPickable(b)} onClick={() => onPick(on ? null : b)}>
            <span><b>{b.title}</b><small>{[b.author, withArea ? b.area : "", bookNote(b)].filter(Boolean).join(" · ")}</small></span>
            {isPickable(b) ? <i aria-hidden="true">{on ? <Icon name="check" size={16} /> : null}</i> : null}
          </button>
        </li>
      );
    })}</ul>
  );
  return (
    <div className={a.page}>
      <button type="button" className={c.back} onClick={onBack}><Icon name="arrow" />뒤로</button>
      <StepBar step={1} total={3} />
      <h1 className={s.title}>어떤 책으로 볼까요?</h1>
      {books.error ? <SectionFailed wide message={books.error} onRetry={books.reload} /> : (
        <div>
          <div className={s.tools} ref={tools}>
            <div className={s.search}>
              <input type="text" enterKeyHint="search" aria-label="책이나 저자 검색" placeholder="책이나 저자를 찾아보세요" value={query} onChange={(e) => { onQuery(e.target.value); toListTop(); }} />
              {query ? <button type="button" aria-label="검색어 지우기" onClick={() => { onQuery(""); toListTop(); }}><Icon name="no" size={20} /></button> : null}
            </div>
            {searching ? null : (
              <div className={s.tabs} role="group" aria-label="영역">
                {areas.map((it) => (
                  <button key={it.name} type="button" aria-pressed={it.name === area} aria-label={`${it.name}, ${leftOf(it) ? `${leftOf(it)}권 남음` : "다 채움"}`} onClick={() => { onArea(it.name); toListTop(); }}>
                    {AREA_LABELS[it.name] ?? it.name}<small data-need={leftOf(it) ? "" : undefined}>{leftOf(it) ? `${leftOf(it)}권 남음` : "다 채움"}</small>
                  </button>
                ))}
              </div>
            )}
          </div>
          <div className={s.list} ref={list} aria-busy={books.loading}>
            {books.loading ? <div inert>{THREE.map((i) => <p key={i} className={c.hint}><Skeleton h="44px" /></p>)}</div>
              : searching ? (found.length ? <><h2 aria-live="polite">{found.length}권을 찾았어요</h2>{rows(found, true)}</> : <div className={s.empty} aria-live="polite"><b>맞는 책을 찾지 못했어요</b><p>다른 제목이나 저자로 찾아보세요.</p></div>)
              : <>
                {current && !leftOf(current) ? <p className={s.tip}>이 영역은 다 채웠어요. 더 합격해도 인증 권수는 늘지 않아요.</p> : null}
                {retry.length ? <><h2 data-hot="">한 번 더 볼 수 있어요</h2>{rows(retry)}</> : null}
                {fresh.length ? <><h2>처음 보는 책 {fresh.length}권</h2>{rows(fresh)}</> : null}
                {blocked.length ? <details><summary>지금 고를 수 없는 책 {blocked.length}권</summary>{rows(blocked)}</details> : null}
              </>}
          </div>
        </div>
      )}
      {picked ? (
        <div className={c.pickBar}>
          <div aria-live="polite"><b>{picked.title}</b><small>{[picked.author, picked.state === "RETRY" ? "이번이 마지막 기회예요" : "두 번까지 볼 수 있어요"].filter(Boolean).join(" · ")}</small></div>
          <Button variant="main" onClick={onNext}>날짜 고르기</Button>
        </div>
      ) : null}
    </div>
  );
}
