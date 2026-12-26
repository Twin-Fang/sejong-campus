import { useCallback, useState } from "react";
import type { Paged } from "@/lib/api";
import { attempt } from "@/lib/community";
import { useLoad } from "@/lib/useLoad";

/** 스무 개씩 이어 받는 목록. load는 렌더할 때마다 바뀌지 않는 함수여야 한다. rows가 없으면 받는 중이거나 실패했다. more가 없으면 끝까지 받았다 */
export function usePages<T>(load: (page: number) => Promise<Paged<T>>) {
  const { value: first, failure } = useLoad(useCallback(() => load(0), [load]));
  const [rest, setRest] = useState<T[]>([]), [pages, setPages] = useState(1), [busy, setBusy] = useState(false);
  async function next() {
    setBusy(true);
    await attempt(async () => { const { content } = await load(pages); setRest([...rest, ...content]); setPages(pages + 1); });
    setBusy(false);
  }
  return { rows: first && [...first.content, ...rest], failure, more: first && pages < first.page.totalPages ? next : undefined, busy };
}
