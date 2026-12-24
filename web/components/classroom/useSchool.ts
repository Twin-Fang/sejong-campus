import { useCallback, useEffect, useState } from "react";
import { ApiError, SCHOOL_LOGIN_REQUIRED } from "@/lib/api";

type Loaded<T> = { key: string; data: T | null; error: string; disconnected: boolean };

/** 학교에서 읽어 오는 값. key가 바뀌면 다시 읽고 옛 응답은 버린다. 학교 접속이 끊겼으면 disconnected가 참이고, 이은 뒤 reload를 부른다. */
export function useSchool<T>(load: () => Promise<T>, key: string) {
  const [attempt, setAttempt] = useState(0);
  const [state, setState] = useState<Loaded<T> | null>(null);
  const current = `${key}#${attempt}`;
  useEffect(() => {
    let stale = false;
    load().then(
      (data) => { if (!stale) setState({ key: current, data, error: "", disconnected: false }); },
      (err) => {
        if (stale) return;
        const disconnected = err instanceof ApiError && err.reason === SCHOOL_LOGIN_REQUIRED;
        setState({ key: current, data: null, error: err instanceof ApiError ? err.message : "잠시 뒤 다시 시도해 주세요.", disconnected });
      },
    );
    return () => { stale = true; };
    // load는 key가 같으면 같은 일을 한다
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [current]);
  const reload = useCallback(() => setAttempt((n) => n + 1), []);
  const loading = state?.key !== current;
  return { data: loading ? null : state.data, error: loading ? "" : state.error, disconnected: !loading && state.disconnected, loading, reload };
}
