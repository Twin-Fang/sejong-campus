"use client";

import Link from "next/link";
import { usePathname } from "next/navigation";
import { useEffect } from "react";
import { useMaybeMe } from "@/lib/me";
import { loadMissions, setMissionBoard, useMissionBoard } from "@/lib/missions";
import { AllMenu } from "./AllMenu";
import { Icon } from "./Icon";
import { Logo } from "./Logo";
import { isPlace, PLACES } from "./Nav";
import { ThemeToggle } from "./ThemeToggle";
import { Wordmark } from "./Wordmark";
import s from "./Nav.module.css";

/** 머리줄: 로고, 메뉴(761px 이상), 로그인 전이면 "로그인"·로그인했으면 남은 크레딧, 해·달 버튼, 전체 메뉴 버튼. 휴대폰에서는 메뉴가 빠지고 아래 탭이 대신한다. */
export function Header() {
  const current = usePathname(), me = useMaybeMe(), board = useMissionBoard();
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
    <header className={s.top}>
      <Link href="/" className={s.brand}><Logo code={me?.avatar} /><Wordmark /></Link>
      <nav aria-label="주요 화면">
        {PLACES.map((p) => (
          <Link key={p.href} href={p.href} aria-current={isPlace(current, p.href) ? "page" : undefined}>{p.label}</Link>
        ))}
      </nav>
      {/* next/link는 #만 바뀌면 hashchange를 내지 않아 내 정보 안에서는 a를 쓴다 */}
      {!me ? <Link href="/login" className={s.login}>로그인</Link> : current === "/me" ? <a href="#credit" {...wallet} /> : <Link href="/me#credit" {...wallet} />}
      <ThemeToggle />
      <AllMenu />
    </header>
  );
}
