"use client";

import { useRouter } from "next/navigation";
import { useCallback, useEffect, useState } from "react";
import { ApiError } from "@/lib/api";

const LATER = "지금은 불러오지 못했어요. 잠시 뒤 다시 시도해 주세요.";

/** 401이면 로그인 화면으로 보내고, 아니면 화면에 보일 글을 돌려준다. */
export function useFail() {
  const router = useRouter();
  return useCallback((err: unknown, fallback = LATER) => {
    if (err instanceof ApiError && err.status === 401) { router.replace("/admin/login"); return ""; }
    return err instanceof ApiError ? err.message : fallback;
  }, [router]);
}

/** 관리자 자료 하나를 읽는다. load는 화면 밖에 있는 함수여야 다시 읽기를 되풀이하지 않는다. */
export function useLoad<T>(load: () => Promise<T>) {
  const fail = useFail();
  const [data, setData] = useState<T | null>(null);
  const [error, setError] = useState("");
  const reload = useCallback(
    () => load().then((next) => { setData(next); setError(""); }, (err) => setError(fail(err))),
    [load, fail],
  );
  useEffect(() => { void reload(); }, [reload]);
  return { data, setData, error, reload };
}
