"use client";

import { useParams, usePathname } from "next/navigation";
import { useEffect, useEffectEvent } from "react";
import { recordScreen } from "@/lib/analytics";

/** 화면을 옮길 때마다 이용 통계에 한 번씩 남긴다. 관리자 화면에는 두지 않는다 */
export function ScreenAnalytics() {
  const path = usePathname(), params = useParams();
  const record = useEffectEvent(() => recordScreen(path, params));
  useEffect(() => record(), [path]);
  return null;
}
