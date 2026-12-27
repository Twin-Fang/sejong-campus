"use client";

import { usePathname, useSearchParams } from "next/navigation";
import { Suspense, useSyncExternalStore } from "react";
import { getReturnPath } from "@/lib/returnPath";
import { invitePath, openInApp, share, sharedPath } from "@/lib/share";
import { toast } from "@/lib/toast";
import s from "./ShareBar.module.css";

const subscribe = () => () => {};

/** 주고받는 화면의 "공유하기"와 휴대폰의 "앱에서 열기"(초대 화면 포함). 로그인 화면에서는 보려던 화면을 앱에서 연다. */
export function ShareBar() {
  return <Suspense><Bar /></Suspense>;
}

function Bar() {
  const current = usePathname(), search = useSearchParams().toString();
  // 서버는 휴대폰인지 몰라서 브라우저에서만 알아낸다
  const agent = useSyncExternalStore(subscribe, () => navigator.userAgent, () => "");
  if (!agent) return null;
  const login = current === "/login", url = login ? getReturnPath() : `${current}?${search}`;
  const shared = sharedPath(url), path = shared ?? invitePath(url), phone = /android|iphone|ipad|ipod/i.test(agent);
  // 컴퓨터에는 열 앱이 없어 "공유하기"만 남는데, 로그인 화면과 초대 화면에는 그것도 없다
  // 피드의 글은 글 아래의 종이비행기로 보낸다
  const shares = !login && shared && !shared.startsWith("/community/feed/");
  if (!path || (!phone && !shares)) return null;

  return (
    <div className={s.bar} data-login={login || undefined} data-over={path.startsWith("/map") || undefined}>
      {!shares ? null : <button type="button" onClick={() => void share(location.origin + path, "지금은 공유하지 못했어요. 주소창의 주소를 복사해 주세요.")}>공유하기</button>}
      {phone ? <button type="button" onClick={() => { if (!openInApp(path)) toast("메뉴에서 ‘외부 브라우저에서 열기’를 누르면 앱으로 갈 수 있어요."); }}>앱에서 열기</button> : null}
    </div>
  );
}
