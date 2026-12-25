"use client";

import Link from "next/link";
import { usePathname, useSearchParams } from "next/navigation";
import { useEffect } from "react";
import { useMaybeMe } from "@/lib/me";
import { loadMissions, setMissionBoard, useMissionBoard } from "@/lib/missions";
import { AllMenu } from "./AllMenu";
import { ChatButton } from "./chat/ChatButton";
import { Icon } from "./Icon";
import { Logo } from "./Logo";
import { isInPlace, NewDot, PLACES } from "./Nav";
import { NotificationBell } from "./notifications/NotificationBell";
import { serviceOf, serviceTab, type Tab } from "./service";
import { leaveLabel, useLeaveService } from "./ServiceMove";
import { Wordmark } from "./Wordmark";
import s from "./Nav.module.css";

/** 머리줄: 로고, 메뉴(761px 이상), 로그인 전이면 "로그인"·로그인했으면 남은 크레딧, 채팅, 알림, 전체 메뉴 버튼. 휴대폰에서는 메뉴가 빠지고 아래 탭이 대신한다. 서비스 안에서는 로고 옆에 이름이 붙고 메뉴가 그 서비스의 것이 되며, 휴대폰에서는 이름만 남는다(커뮤니티처럼 본체의 갈래면 탭 이름과 전체 메뉴). */
export function Header() {
  const current = usePathname(), search = useSearchParams().toString(), me = useMaybeMe(), board = useMissionBoard();
  const service = serviceOf(current), leave = useLeaveService();
  const places: Tab[] = service?.tabs ?? PLACES, chosen = service && places[serviceTab(service, current, search)];
  const id = me?.id, spent = me?.credit;
  // 질문하거나 공지를 저장하고 옮겨 오면 받을 수 있는 보상이 바뀐다. 점은 없어도 쓰는 데 지장이 없어 실패하면 그대로 둔다
  useEffect(() => {
    if (id) loadMissions().catch(() => {});
    else setMissionBoard(null);
  }, [id, spent, current]);
  const balance = (board?.balance ?? me?.credit ?? 0).toLocaleString("ko-KR");
  const claimable = Boolean(board?.claimable);
  const wallet = {
    className: s.wallet, "data-wallet": true, "data-new": claimable ? "" : undefined,
    "aria-label": `남은 크레딧 ${balance}${claimable ? ", 받을 수 있는 보상이 있어요" : ""}`,
    children: <><Icon name="coin" size={20} />{balance}</>,
  };
  return (
    <header className={s.top} data-service={service && (service.branch ? "branch" : "own")}>
      <Link href="/" className={s.brand}><Logo code={me?.avatar} /><Wordmark /></Link>
      {service ? <strong className={s.service} data-service-name><span className={s.wideName}>{service.name}</span><span className={s.phoneName}>{service.branch ? chosen?.label : service.name}</span></strong> : null}
      <nav aria-label={service ? `${service.name} 메뉴` : "주요 화면"} data-service-menu>
        {places.map((p) => (
          <Link key={p.href} href={p.href} aria-current={(chosen ? p === chosen : isInPlace(current, p)) ? "page" : undefined}>{p.wideLabel ?? p.label}<NewDot tab={p} /></Link>
        ))}
      </nav>
      {service ? <button type="button" className={`hit ${s.leave}`} aria-label={leaveLabel(current)} onClick={leave}><Icon name="arrow" size={18} /><span>{leaveLabel(current)}</span></button> : null}
      {/* next/link는 #만 바뀌면 hashchange를 내지 않아 내 정보 안에서는 a를 쓴다 */}
      {!me ? <Link href="/login" className={s.login}>로그인</Link> : current === "/me" ? <a href="#credit" {...wallet} /> : <Link href="/me#credit" {...wallet} />}
      {/* 채팅 탭이 따로 있는 서비스에서는 뺀다 */}
      {service?.tabs.some((it) => it.chat) ? null : <ChatButton />}
      <NotificationBell />
      <AllMenu />
    </header>
  );
}
