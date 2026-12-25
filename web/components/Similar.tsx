import { useEffect, useState, type ReactNode } from "react";
import s from "./similar.module.css";

// 답이 늦으면 못 찾았다는 안내를 더 미루지 않는다
const GIVE_UP = 5000;

/** 검색어와 뜻이 비슷한 것. 답을 기다리는 동안은 null이고, 검색어가 없거나 받지 못하면 비어 있다. 치는 대로 찾는 화면은 typing만큼 기다렸다가 묻는다. */
export function useSimilar<T>(query: string, load: (query: string) => Promise<T[]>, typing = 0): T[] | null {
  const [found, setFound] = useState<{ query: string; items: T[] }>({ query: "", items: [] });
  useEffect(() => {
    if (!query) return;
    let alive = true;
    const show = (items: T[]) => { clearTimeout(waiting); if (alive) setFound({ query, items }); };
    // 글자로 찾은 결과가 이미 보이므로 실패는 알리지 않는다
    const asking = setTimeout(() => load(query).then(show, () => show([])), typing);
    const waiting = setTimeout(() => show([]), typing + GIVE_UP);
    return () => { alive = false; clearTimeout(asking); clearTimeout(waiting); };
    // eslint-disable-next-line react-hooks/exhaustive-deps -- load는 그릴 때마다 새 함수고, 거르는 조건이 바뀌면 목록을 key로 새로 그린다
  }, [query]);
  return !query ? [] : found.query === query ? found.items : null;
}

/** 글자로 찾은 글 아래에 따로 보이는 비슷한 글. alone이면 글자로 찾은 글이 없다 */
export function SimilarPosts<T>({ items, alone, children }: { items: T[]; alone: boolean; children: (items: T[]) => ReactNode }) {
  if (!items.length) return null;
  return (
    <section className={s.similar}>
      <h2 className={s.title}>{alone ? `대신 비슷한 글 ${items.length}개를 찾았어요` : `비슷한 글도 ${items.length}개 있어요`}</h2>
      {children(items)}
    </section>
  );
}
