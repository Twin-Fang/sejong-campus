"use client";

import { usePathname, useRouter, useSearchParams } from "next/navigation";
import { useEffect, useLayoutEffect, useRef } from "react";
import { toastBelowHeader } from "@/lib/toast";
import { serviceOf } from "./service";

const KEY = "cg_before_service";
const TOAST_DELAY_MS = 180;
const EASE = "cubic-bezier(.2, .7, .2, 1)";

type Entry = { key: string; index: number; url: string | null };
type NavigationApi = { currentEntry: Entry | null; entries: () => Entry[]; traverseTo: (key: string) => unknown };

// 알림이 여는 /chat은 서비스의 방으로 넘겨 주기만 한다
const isMain = (path: string) => !serviceOf(path) && !/^\/(login|onboarding|admin|chat)(\/|$)/.test(path);

/** 서비스에 들어오기 전 본체 화면으로 나간다. 새로 쌓지 않고 방문 기록을 그 자리까지 되감아, 뒤로 가기를 눌러도 서비스로 되돌아오지 않는다. */
export function useLeaveService() {
  const router = useRouter();
  return () => {
    const navigation = (window as { navigation?: NavigationApi }).navigation;
    // 방문 기록을 읽지 못하는 브라우저에서는 적어 둔 주소로 바꾼다
    if (!navigation) return router.replace(sessionStorage.getItem(KEY) ?? "/");
    const now = navigation.currentEntry?.index ?? 0;
    const before = navigation.entries().slice(0, now).reverse().find((it) => it.url && isMain(new URL(it.url).pathname));
    if (before) navigation.traverseTo(before.key);
    else router.replace("/");
  };
}

/** "동아리로", "대학원으로"처럼 받침에 맞춘다. 받침이 없거나 ㄹ이면 "로"다 */
function toward(name: string) {
  const last = (name.charCodeAt(name.length - 1) - 0xac00) % 28;
  return `${name}${last > 0 && last !== 8 ? "으로" : "로"}`;
}

/** 본체와 서비스를 오갈 때의 움직임과 토스트. 처음 열거나 새로 고친 화면에서는 아무 일도 하지 않는다. */
export function ServiceMove() {
  const path = usePathname(), search = useSearchParams().toString(), name = serviceOf(path)?.name;
  const last = useRef(name);
  useEffect(() => {
    if (isMain(path)) sessionStorage.setItem(KEY, path + (search && `?${search}`) + location.hash);
  }, [path, search]);
  useLayoutEffect(() => {
    if (last.current === name) return;
    last.current = name;
    if (!matchMedia("(prefers-reduced-motion: reduce)").matches) {
      document.querySelector("main")?.animate([{ opacity: 0, transform: "translateY(12px)" }, { opacity: 1, transform: "none" }], { duration: 300, easing: EASE });
      document.querySelectorAll("[data-service-name], [data-service-menu] a").forEach((el) => el.animate([{ opacity: 0 }, { opacity: 1 }], { duration: 180, easing: EASE }));
    }
    // 넓은 화면은 주소와 머리줄이 바뀐 것을 알려 준다
    if (!matchMedia("(max-width: 760px)").matches) return;
    const timer = setTimeout(() => toastBelowHeader(name ? `${toward(name)} 이동했어요` : "세종캠퍼스로 돌아왔어요"), TOAST_DELAY_MS);
    return () => clearTimeout(timer);
  }, [name]);
  return null;
}
