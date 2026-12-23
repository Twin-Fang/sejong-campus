import { useEffect, useState } from "react";

/** 지난 방문 시각. 들어올 때 한 번 읽고, 화면을 떠날 때 지금으로 바꾼다. 처음이면 null. */
export function useLastSeen(key: string): string | null {
  const [seen] = useState(() => localStorage.getItem(key));
  useEffect(() => {
    const leave = () => localStorage.setItem(key, new Date().toISOString());
    addEventListener("pagehide", leave);
    return () => { removeEventListener("pagehide", leave); leave(); };
  }, [key]);
  return seen;
}
