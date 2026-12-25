import { useEffect, useState } from "react";
import { reasonOf } from "./community";

/** 화면의 한 구역이 쓸 자료를 받는다. value와 error가 모두 비어 있으면 받는 중이다. 까닭에 따라 화면이 달라지면 failure를 본다. load는 렌더할 때마다 바뀌지 않는 함수여야 한다. */
export function useLoad<T>(load: () => Promise<T>) {
  const [found, setFound] = useState<{ value?: T; error?: string; failure?: unknown }>({}), [tries, setTries] = useState(0);
  useEffect(() => {
    let alive = true;
    load().then((value) => { if (alive) setFound({ value }); }, (err) => { if (alive) setFound({ error: reasonOf(err), failure: err }); });
    return () => { alive = false; };
  }, [load, tries]);
  return { ...found, retry: () => { setFound({}); setTries(tries + 1); } };
}
