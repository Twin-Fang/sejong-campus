"use client";

import { usePathname } from "next/navigation";
import { useEffect } from "react";
import { rememberScreen } from "@/lib/environment";

/** 오류 제보에 함께 보낼 "보던 화면"을 옮겨 다닐 때마다 남긴다 */
export function ScreenMemory() {
  const path = usePathname();
  useEffect(() => rememberScreen(path), [path]);
  return null;
}
