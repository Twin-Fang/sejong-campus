"use client";

import { useEffect, useState, type ReactNode } from "react";
import { Button } from "@/components/Button";
import { Skeleton, THREE, Waiting } from "@/components/Skeleton";
import { SectionFailed } from "@/components/state/AppStates";
import type { Paged } from "@/lib/api";
import { attempt, reasonOf } from "@/lib/community";
import s from "./shop.module.css";

export const RowsSkeleton = () => <Waiting><ul className={s.rows}>{THREE.map((i) => <li key={i}><div className={s.shop}><Skeleton w="72px" h="72px" radius="16" /><span><b><Skeleton w="7em" /></b><small><Skeleton w="5em" /></small><small><Skeleton w="11em" /></small></span></div></li>)}</ul></Waiting>;

/** 나누어 받는 가게 목록. load는 렌더할 때마다 바뀌지 않아야 하고, 조건이 바뀌면 key로 새로 그린다 */
export function PagedRows<T extends { id: string }>({ load, row, empty, count }: { load: (page: number) => Promise<Paged<T>>; row: (it: T) => ReactNode; empty: ReactNode; /** 몇 곳인지 보일지 */ count?: boolean }) {
  const [found, setFound] = useState<Paged<T> | null>(null), [error, setError] = useState(""), [loading, setLoading] = useState(false), [tries, setTries] = useState(0);
  useEffect(() => {
    let alive = true;
    load(0).then((page) => { if (alive) setFound(page); }, (err) => { if (alive) setError(reasonOf(err)); });
    return () => { alive = false; };
  }, [load, tries]);
  async function more() {
    setLoading(true);
    await attempt(async () => {
      const next = await load(found!.page.number + 1);
      setFound((now) => ({ ...next, content: [...now!.content, ...next.content.filter((it) => !now!.content.some((old) => old.id === it.id))] }));
    });
    setLoading(false);
  }
  if (error) return <SectionFailed className={s.none} message={`가게를 불러오지 못했어요. ${error}`} onRetry={() => { setError(""); setTries(tries + 1); }} />;
  if (!found) return <RowsSkeleton />;
  if (!found.content.length) return empty;
  return (
    <>
      {count ? <div className={s.count}><b role="status">{found.page.totalElements.toLocaleString("ko-KR")}곳</b></div> : null}
      <ul className={s.rows}>{found.content.map((it) => <li key={it.id}>{row(it)}</li>)}</ul>
      {found.page.number + 1 < found.page.totalPages ? <div className={s.loadMore}><Button disabled={loading} onClick={() => void more()}>가게 더 보기</Button></div> : null}
    </>
  );
}
