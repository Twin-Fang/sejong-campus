"use client";

import { useRouter } from "next/navigation";
import { Icon } from "./Icon";
import { leaveWith } from "./LeaveGuard";

/** 지나온 화면으로 돌아간다. 주소로 바로 들어와 돌아갈 곳이 없으면 home으로 간다. */
export function useGoBack(home = "/") {
  const router = useRouter();
  return () => leaveWith(() => (history.length > 1 ? router.back() : router.push(home)));
}

/** "뒤로". 지금 화면의 이름을 적으려면 label을 준다 */
export function BackLink({ className, label = "뒤로", home }: { className: string; label?: string; home?: string }) {
  const goBack = useGoBack(home);
  return <button type="button" className={className} onClick={goBack}><Icon name="arrow" />{label}</button>;
}
