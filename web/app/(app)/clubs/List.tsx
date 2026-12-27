import { type ReactNode } from "react";
import { Button } from "@/components/Button";
import c from "@/components/community/community.module.css";
import { Skeleton, THREE, Waiting } from "@/components/Skeleton";
import { SectionFailed } from "@/components/state/AppStates";
import type { Paged } from "@/lib/api";
import { reasonOf } from "@/lib/community";
import s from "./clubs.module.css";
import { usePages } from "./usePages";

/** 공지, 행사, 투표 목록. load는 렌더할 때마다 바뀌지 않는 함수여야 하고, 다른 목록으로 바꾸면 key를 바꾼다. what은 "공지를"처럼 적는다 */
export function List<T>({ load, what, empty, children }: { load: (page: number) => Promise<Paged<T>>; what: string; empty: string; children: (row: T) => ReactNode }) {
  const { rows, failure, more, busy } = usePages(load);
  if (failure) return <SectionFailed className={c.none} message={`${what} 불러오지 못했어요. ${reasonOf(failure)}`} />;
  if (!rows) return <Waiting><ul className={s.rows}>{THREE.map((i) => <li key={i}><Skeleton w="100%" h="76px" /></li>)}</ul></Waiting>;
  return (
    <>
      {rows.length ? <ul className={s.rows}>{rows.map(children)}</ul> : <p className={s.quiet}>{empty}</p>}
      {more ? <div className={c.more}><Button disabled={busy} onClick={() => void more()}>더 보기</Button></div> : null}
    </>
  );
}
