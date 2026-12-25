"use client";

import { usePathname } from "next/navigation";
import { useEffect, useRef, useState } from "react";
import { SIGNED_OUT } from "./api";
import { useMe } from "./me";

// 로그인이 풀려 닫힌 화면에 적던 것. 주소나 저장소에 넣지 않고 화면 상태(메모리)에만 둔다
const kept = new Map<string, unknown>();

/** useState와 같다. 적는 중에 로그인이 풀렸으면, 같은 학생이 다시 로그인해 같은 화면을 열 때 적던 값으로 한 번 시작한다. name은 한 화면 안에서 겹치지 않게 준다. */
export function useKept<T>(name: string, initial: T) {
  const key = `${useMe().id} ${usePathname()} ${name}`;
  const [first] = useState(initial);
  const state = useState<T>(() => (kept.has(key) ? (kept.get(key) as T) : initial));
  const latest = useRef(state[0]);
  useEffect(() => { latest.current = state[0]; });
  useEffect(() => {
    kept.delete(key);
    const keep = () => { if (latest.current !== first) kept.set(key, latest.current); };
    window.addEventListener(SIGNED_OUT, keep);
    return () => window.removeEventListener(SIGNED_OUT, keep);
  }, [key, first]);
  return state;
}
