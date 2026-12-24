"use client";

import { Button } from "@mantine/core";
import { useCallback, useState, type ReactNode } from "react";
import type { Paged } from "@/lib/api";
import { useLoad } from "../useLoad";
import s from "./members.module.css";

/** 서버가 나눠 주는 목록 한 쪽과 쪽 넘기기. load는 화면 밖에 있거나 useCallback으로 고정한 함수여야 한다. */
export function PagedList<T>({ load, unit, empty, children }: { load: (page: number) => Promise<Paged<T>>; unit: string; empty: string; children: (rows: T[], reload: () => void) => ReactNode }) {
  const [page, setPage] = useState(0);
  const { data, error, reload } = useLoad(useCallback(() => load(page), [load, page]));
  if (error) return <div role="alert"><p>{error}</p><Button variant="default" onClick={() => void reload()}>다시 시도하기</Button></div>;
  if (!data) return <p role="status">불러오고 있어요</p>;
  const { number, totalElements, totalPages } = data.page;
  // 마지막 쪽의 것을 모두 처리해 비면 앞쪽으로 간다
  if (!data.content.length && number > 0 && number === page) setPage(number - 1);
  if (!totalElements) return <p className={s.empty}>{empty}</p>;
  const loading = number !== page;
  return (
    <>
      <p className={s.count}>모두 {totalElements.toLocaleString("ko-KR")}{unit}</p>
      {children(data.content, () => void reload())}
      {totalPages > 1 ? (
        <nav className={s.pager} aria-label="쪽 넘기기">
          <Button variant="default" disabled={loading || number === 0} onClick={() => setPage(number - 1)}>이전</Button>
          <span aria-live="polite">{number + 1} / {totalPages}</span>
          <Button variant="default" disabled={loading || number + 1 >= totalPages} onClick={() => setPage(number + 1)}>다음</Button>
        </nav>
      ) : null}
    </>
  );
}
