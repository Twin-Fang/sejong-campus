"use client";

import { useRouter } from "next/navigation";
import { Icon } from "./Icon";

/** 지나온 화면으로 돌아간다. 주소로 바로 들어와 돌아갈 곳이 없으면 홈으로 간다. */
export function useGoBack() {
  const router = useRouter();
  return () => (history.length > 1 ? router.back() : router.push("/"));
}

/** "뒤로" */
export function BackLink({ className }: { className: string }) {
  const goBack = useGoBack();
  return <button type="button" className={className} onClick={goBack}><Icon name="arrow" />뒤로</button>;
}
