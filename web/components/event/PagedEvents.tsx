"use client";

import { useState } from "react";
import { Button } from "@/components/Button";
import { SectionFailed } from "@/components/state/AppStates";
import type { EventSummary, Paged } from "@/lib/api";
import { attempt } from "@/lib/community";
import { useLoad } from "@/lib/useLoad";
import { EventRows, EventRowsSkeleton } from "./EventRows";
import s from "./event.module.css";

/** 한 쪽씩 더 받는 행사 목록. load는 화면 밖에 있는 함수여야 한다. 기기 시각은 며칠 지난 행사인지 볼 때만 쓴다 */
export function PagedEvents({ load, hosted, empty }: { load: (page: number) => Promise<Paged<EventSummary>>; hosted?: boolean; empty: string }) {
  const [first] = useState(() => () => load(0)), { value, error, retry } = useLoad(first), [now] = useState(Date.now);
  const [more, setMore] = useState<{ rows: EventSummary[]; page: number }>({ rows: [], page: 0 }), [busy, setBusy] = useState(false);
  if (error) return <SectionFailed message={`행사를 불러오지 못했어요. ${error}`} onRetry={retry} />;
  if (!value) return <EventRowsSkeleton />;
  const known = new Set(value.content.map((it) => it.id)), rows = [...value.content, ...more.rows.filter((it) => !known.has(it.id))];
  if (!rows.length) return <p className={s.note}>{empty}</p>;
  async function next() {
    setBusy(true);
    await attempt(async () => {
      const page = more.page + 1, { content } = await load(page);
      setMore((it) => ({ rows: [...it.rows, ...content], page }));
    });
    setBusy(false);
  }
  return <><EventRows events={rows} now={now} hosted={hosted} />{more.page + 1 < value.page.totalPages ? <div className={s.more}><Button disabled={busy} onClick={() => void next()}>더 보기</Button></div> : null}</>;
}
