"use client";

import { useEffect, useState, type ReactNode } from "react";
import { Button } from "@/components/Button";
import c from "@/components/community/community.module.css";
import { SectionFailed } from "@/components/state/AppStates";
import { getGatherings, type Gathering, type GatherType, type PageOf } from "@/lib/api";
import { attempt, reasonOf } from "@/lib/community";
import { GatherRow, RowsSkeleton } from "./GatherRow";
import s from "./gather.module.css";

const SIZE = 20;

/** 조건에 맞는 글과 더 보기. 조건이 바뀌면 key로 새로 그린다. children을 주면 줄 대신 그것으로 그린다 */
export function GatherList({ types, query, soonFirst, empty, children }: { types: readonly GatherType[]; query: string; soonFirst: boolean; empty: ReactNode; children?: (items: Gathering[]) => ReactNode }) {
  const [found, setFound] = useState<PageOf<Gathering> | null>(null), [error, setError] = useState(""), [pages, setPages] = useState(1), [loading, setLoading] = useState(false);
  const key = types.join(",");
  useEffect(() => {
    let alive = true;
    getGatherings({ types: key.split(",") as GatherType[], query, soonFirst }, 0, SIZE).then((page) => { if (alive) setFound(page); }, (err) => { if (alive) setError(reasonOf(err)); });
    return () => { alive = false; };
  }, [key, query, soonFirst]);
  async function more() {
    setLoading(true);
    await attempt(async () => {
      const next = await getGatherings({ types, query, soonFirst }, pages, SIZE);
      // 그사이 새 글이 올라오면 앞에서 본 글이 다음 쪽에 또 온다
      setFound((now) => ({ ...next, content: [...(now?.content ?? []), ...next.content.filter((it) => !now?.content.some((old) => old.id === it.id))] }));
      setPages(pages + 1);
    });
    setLoading(false);
  }
  if (error) return <SectionFailed className={c.none} message={`글을 불러오지 못했어요. ${error}`} />;
  if (!found) return <RowsSkeleton />;
  if (!found.content.length) return empty;
  return (
    <>
      {children ? children(found.content) : <ul className={s.rows}>{found.content.map((it) => <li key={it.id}><GatherRow item={it} /></li>)}</ul>}
      {pages * SIZE < found.page.totalElements ? <div className={c.more}><Button disabled={loading} onClick={more}>글 더 보기</Button></div> : null}
    </>
  );
}
