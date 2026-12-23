"use client";

import { useSyncExternalStore } from "react";
import { isDark, onThemeChange, setDark } from "@/lib/theme";
import { revealFrom } from "@/lib/reveal";
import { Icon } from "./Icon";
import s from "./ui.module.css";

export function ThemeToggle() {
  const dark = useSyncExternalStore(onThemeChange, isDark, () => false);
  function toggle(e: React.MouseEvent<HTMLButtonElement>) {
    const next = !dark;
    revealFrom(e.currentTarget, () => setDark(next));
  }
  return (
    <button type="button" className={`${s.mode} hit`} aria-label={dark ? "밝게 보기" : "어둡게 보기"} onClick={toggle} suppressHydrationWarning>
      <Icon key={dark ? "sun" : "moon"} name={dark ? "sun" : "moon"} />
    </button>
  );
}
