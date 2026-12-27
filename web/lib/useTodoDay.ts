import { useCallback, useEffect, useRef, useState } from "react";
import { getTodoCounts, getTodoDay, setTodoDone, type Todo, type TodoCount, type TodoDay } from "./api";
import { attempt, reasonOf } from "./community";
import { seoulToday } from "./todo";
import { toastError } from "./toast";

/** 화면을 다시 볼 때마다 부른다 */
function useOnVisible(run: () => void) {
  useEffect(() => {
    const onVisible = () => { if (document.visibilityState === "visible") run(); };
    document.addEventListener("visibilitychange", onVisible);
    return () => document.removeEventListener("visibilitychange", onVisible);
  }, [run]);
}

/** 서울의 오늘. 켜 둔 채 자정을 넘겨도 다시 볼 때 바뀐다 */
export function useToday(): string {
  const [today, setToday] = useState(seoulToday);
  useOnVisible(useCallback(() => setToday(seoulToday()), []));
  return today;
}

type Found = { day: string; value?: TodoDay; error?: string };

/** 하루의 할 일과 체크. from과 to를 주면 그 기간의 수도 받는다. 다른 날을 받는 동안에는 value가 비어 있다. */
export function useTodoDay(day: string, from?: string, to?: string) {
  const [found, setFound] = useState<Found | null>(null), [counts, setCounts] = useState<Record<string, TodoCount>>({});
  // 고치는 요청은 누른 순서대로 하나씩 보낸다. 빠르게 두 번 체크해도 마지막에 누른 것이 남는다
  const queue = useRef<Promise<unknown>>(Promise.resolve()), changes = useRef(0), asked = useRef(0);
  const load = useCallback(async () => {
    const mine = ++asked.current;
    for (;;) {
      await queue.current;
      const seen = changes.current;
      const next = await Promise.all([getTodoDay(day), from && to ? getTodoCounts(from, to) : []]).then(([value, rows]) => ({ value, rows, error: undefined }), (err) => ({ value: undefined, rows: [], error: reasonOf(err) }));
      if (mine !== asked.current) return;
      // 받는 동안 체크했으면 받은 것이 옛것이다
      if (seen !== changes.current) continue;
      setFound({ day, value: next.value, error: next.error });
      setCounts((now) => ({ ...now, ...Object.fromEntries(next.rows.map((it) => [it.date, it])) }));
      return;
    }
  }, [day, from, to]);
  useEffect(() => { void load(); }, [load]);
  useOnVisible(load);

  function mark(id: string, done: boolean) {
    changes.current++;
    setFound((now) => (now?.day === day && now.value ? { ...now, value: { ...now.value, categories: now.value.categories.map((it) => ({ ...it, todos: it.todos.map((todo) => (todo.id === id ? { ...todo, done } : todo)) })) } } : now));
  }
  /** 바로 바꿔 보이고, 저장하지 못하면 되돌린다 */
  function toggle({ id, done }: Todo) {
    mark(id, !done);
    queue.current = queue.current.then(() => setTodoDone(id, day, !done)).catch((err) => { mark(id, done); toastError(reasonOf(err)); });
  }
  /** 고치고 나서 다시 받는다. 성공했는지를 돌려준다 */
  async function run(action: () => Promise<unknown>): Promise<boolean> {
    const saving = queue.current.then(() => attempt(action));
    queue.current = saving;
    const ok = await saving;
    await load();
    return ok;
  }
  const shown = found?.day === day ? found : null;
  return { value: shown?.value, error: shown?.error, counts, toggle, run, retry: () => { setFound(null); void load(); } };
}
