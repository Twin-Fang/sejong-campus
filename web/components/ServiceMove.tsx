"use client";

import { usePathname, useRouter, useSearchParams } from "next/navigation";
import { useEffect, useLayoutEffect, useRef } from "react";
import { toastMove } from "@/lib/toast";
import { leaveWith } from "./LeaveGuard";
import { serviceOf } from "./service";

/** 마지막으로 본 본체 화면과, 갈래(커뮤니티)까지 포함한 화면 */
const MAIN_KEY = "cg_before_branch", KEY = "cg_before_service";
const HOME = "세종캠퍼스";
const TOAST_DELAY_MS = 180;
export const EASE = "cubic-bezier(.2, .7, .2, 1)";

type Entry = { key: string; index: number; url: string | null };
type NavigationApi = { currentEntry: Entry | null; entries: () => Entry[]; traverseTo: (key: string) => unknown };

// 알림은 /chat 아래의 방 주소로 여는데, 장터와 동아리의 방이면 그 서비스로 넘겨 준다
const isMain = (path: string) => !serviceOf(path) && !/^\/((login|onboarding|admin)(\/|$)|chat\/.)/.test(path);
/** 본체이거나 본체의 갈래. 다른 서비스에서 나오면 여기로 돌아온다 */
const isBase = (path: string) => isMain(path) || !!serviceOf(path)?.branch;

/** 서비스에 들어오기 전 화면으로 나간다. 갈래에서는 본체로, 다른 서비스에서는 본체나 갈래로 간다. 새로 쌓지 않고 방문 기록을 그 자리까지 되감아, 뒤로 가기를 눌러도 서비스로 되돌아오지 않는다. */
export function useLeaveService() {
  const router = useRouter();
  return () => leaveWith(() => {
    const branch = serviceOf(location.pathname)?.branch, isOut = branch ? isMain : isBase;
    const navigation = (window as { navigation?: NavigationApi }).navigation;
    // 방문 기록을 읽지 못하는 브라우저에서는 적어 둔 주소로 바꾼다
    if (!navigation) return router.replace(sessionStorage.getItem(branch ? MAIN_KEY : KEY) ?? "/");
    const now = navigation.currentEntry?.index ?? 0;
    const before = navigation.entries().slice(0, now).reverse().find((it) => it.url && isOut(new URL(it.url).pathname));
    if (before) navigation.traverseTo(before.key);
    else router.replace("/");
  });
}

/** "동아리로", "대학원으로"처럼 받침에 맞춘다. 받침이 없거나 ㄹ이면 "로"다 */
function toward(name: string) {
  const last = (name.charCodeAt(name.length - 1) - 0xac00) % 28;
  return `${name}${last > 0 && last !== 8 ? "으로" : "로"}`;
}

/** 넓은 화면의 나가는 버튼 이름. 커뮤니티에서 들어온 동아리라면 "커뮤니티로 돌아가기"다 */
export function leaveLabel(path: string) {
  const before = serviceOf(path)?.branch ? null : sessionStorage.getItem(KEY);
  return `${toward((before && serviceOf(new URL(before, location.origin).pathname)?.name) || HOME)} 돌아가기`;
}

/** 본체와 서비스를 오갈 때의 움직임과 토스트. 처음 열거나 새로 고친 화면에서는 아무 일도 하지 않는다. */
export function ServiceMove() {
  const path = usePathname(), search = useSearchParams().toString(), service = serviceOf(path);
  const last = useRef(service);
  // 본체에서 프로필만 보고 돌아갈 때는 옮겨 다닌다고 느끼지 않아 알리지 않는다
  const isProfileOnly = useRef(false);
  const timer = useRef<ReturnType<typeof setTimeout>>(undefined);
  useEffect(() => {
    const here = path + (search && `?${search}`) + location.hash;
    if (isMain(path)) sessionStorage.setItem(MAIN_KEY, here);
    if (isBase(path)) sessionStorage.setItem(KEY, here);
  }, [path, search]);
  useLayoutEffect(() => {
    const before = last.current;
    if (before === service) return;
    last.current = service;
    clearTimeout(timer.current);
    const wasProfileOnly = isProfileOnly.current;
    isProfileOnly.current = !before && path.startsWith("/members/");
    const still = matchMedia("(prefers-reduced-motion: reduce)").matches;
    if (!still) document.querySelectorAll("[data-service-name], [data-service-menu] a").forEach((el) => el.animate([{ opacity: 0 }, { opacity: 1 }], { duration: 180, easing: EASE }));
    // transform을 쓰면 화면에 붙은 글쓰기 버튼까지 본문을 따라 자리가 바뀐다
    if (!still) document.querySelector("main")?.animate([{ opacity: 0, position: "relative", top: "12px" }, { opacity: 1, position: "relative", top: "0px" }], { duration: 300, easing: EASE });
    // 넓은 화면은 주소와 머리줄이 바뀐 것을 알려 준다
    if (isProfileOnly.current || (wasProfileOnly && !service) || !matchMedia("(max-width: 760px)").matches) return;
    // 다른 서비스에서 갈래로 나온 것은 돌아온 것이다
    const isReturn = !service || Boolean(service.branch && before), name = service?.name ?? HOME;
    const message = `${toward(name)} ${isReturn ? "돌아왔어요" : "이동했어요"}`;
    timer.current = setTimeout(() => toastMove(message, { name, icon: service?.icon }), TOAST_DELAY_MS);
  }, [service, path]);
  return null;
}
