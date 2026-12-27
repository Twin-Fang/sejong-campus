"use client";

import { useEffect, useState } from "react";
import { Button } from "./Button";
import { Dialog } from "./Dialog";

type Go = () => void;
type NavigateEvent = Event & { navigationType: string; destination: { key: string } };
type NavigationApi = EventTarget & { traverseTo: (key: string) => unknown };

// 지금 화면에서 적던 것이 있을 때만 있다
let ask: ((go: Go) => void) | null = null;
/** 링크가 아닌 버튼으로 화면을 떠날 때 쓴다. 적던 것이 있으면 먼저 묻고, 없으면 바로 간다. */
export const leaveWith = (go: Go) => (ask ? ask(go) : go());

/** 적은 것이 있을 때(dirty) 나가기 전에 묻는다: 뒤로 가기, 링크, 탭 닫기. 올린 뒤의 router.replace와 로그인이 풀려 옮겨 가는 것은 묻지 않는다. dirty인 동안에는 dialog를 꼭 그린다. */
export function useAskLeave(dirty: boolean, title: string, desc: string, stay = "닫기") {
  const [held, setHeld] = useState<{ go: Go } | null>(null);
  useEffect(() => {
    if (!dirty) return;
    let leaving = false;
    const hold = (go: Go) => setHeld({ go: () => { leaving = true; ask = null; go(); } });
    const onClick = (e: MouseEvent) => {
      const link = e.target instanceof Element ? e.target.closest<HTMLAnchorElement>("a[href]") : null;
      const elsewhere = e.button !== 0 || e.metaKey || e.ctrlKey || e.shiftKey || e.altKey || link?.target === "_blank" || link?.hasAttribute("download");
      if (leaving || !link || elsewhere || !link.protocol.startsWith("http") || link.href === location.href) return;
      e.preventDefault();
      e.stopPropagation();
      hold(() => link.click()); // 링크가 하던 일(움직임, 메뉴 닫기)도 그대로 한다
    };
    // 브라우저의 뒤로 가기. 알려 주지 않는 브라우저에서는 막을 수 없어 화면 안의 뒤로만 묻는다
    const navigation = (window as { navigation?: NavigationApi }).navigation;
    const onNavigate = (event: Event) => {
      const e = event as NavigateEvent;
      if (leaving || e.navigationType !== "traverse" || !e.cancelable) return;
      e.preventDefault();
      hold(() => navigation?.traverseTo(e.destination.key));
    };
    const onUnload = (e: BeforeUnloadEvent) => { if (!leaving) e.preventDefault(); };
    ask = hold;
    window.addEventListener("click", onClick, true);
    window.addEventListener("beforeunload", onUnload);
    navigation?.addEventListener("navigate", onNavigate);
    return () => {
      if (ask === hold) ask = null;
      window.removeEventListener("click", onClick, true);
      window.removeEventListener("beforeunload", onUnload);
      navigation?.removeEventListener("navigate", onNavigate);
    };
  }, [dirty]);
  const dialog = (
    <Dialog open={held !== null} onClose={() => setHeld(null)} title={title} actions={<>
      <Button onClick={() => setHeld(null)}>{stay}</Button>
      <Button variant="danger" onClick={() => { setHeld(null); held?.go(); }}>나가기</Button>
    </>}>{desc}</Dialog>
  );
  return { ask: leaveWith, dialog };
}

/** 글쓰기 화면에 두면, 적은 것(now)이 처음 값(from)과 다를 때 나가기 전에 묻는다. 문구를 화면에 맞추려면 useAskLeave를 쓴다. */
export function LeaveGuard({ now, from }: { now: unknown[]; from: unknown[] }) {
  return useAskLeave(JSON.stringify(now) !== JSON.stringify(from), "쓰던 글을 두고 나갈까요?", "지금 나가면 적은 내용이 사라져요.", "계속 쓰기").dialog;
}
