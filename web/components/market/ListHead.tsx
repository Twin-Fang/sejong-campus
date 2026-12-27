"use client";

import { useEffect, useRef, useState, type ReactNode } from "react";
import type { MarketType } from "@/lib/api";
import n from "./item.module.css";

// 이만큼은 움직여야 방향이 바뀐 것으로 본다. 맨 위(HEAD 안)에서는 늘 보인다
const MOVED = 6, HEAD = 68;

/** 목록 위의 고르는 줄. 휴대폰에서는 내릴 때 서비스 머리줄과 함께 올라가고, 올리면 돌아온다. */
export function ListHead({ chosen, children }: { chosen?: MarketType; children: ReactNode }) {
  const [down, setDown] = useState(false), box = useRef<HTMLDivElement>(null);
  useEffect(() => {
    let last = window.scrollY;
    const look = () => {
      const now = window.scrollY;
      if (now > HEAD && Math.abs(now - last) < MOVED) return;
      setDown(now > HEAD && now > last);
      last = now;
    };
    window.addEventListener("scroll", look, { passive: true });
    return () => window.removeEventListener("scroll", look);
  }, []);
  // 휴대폰에서는 고른 종류가 화면 밖에 있을 수 있다
  useEffect(() => {
    const row = box.current?.firstElementChild, picked = row?.querySelector<HTMLElement>("[aria-pressed=true]");
    if (row && picked) row.scrollLeft = picked.offsetLeft - (row.clientWidth - picked.offsetWidth) / 2;
  }, [chosen]);
  return <div ref={box} className={n.listHead} data-down={down ? "" : undefined}>{children}</div>;
}
