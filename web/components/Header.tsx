"use client";

import Link from "next/link";
import { usePathname } from "next/navigation";
import { useMaybeMe } from "@/lib/me";
import { AllMenu } from "./AllMenu";
import { Logo } from "./Logo";
import { isPlace, PLACES } from "./Nav";
import { ThemeToggle } from "./ThemeToggle";
import { Wordmark } from "./Wordmark";
import s from "./Nav.module.css";

/** 머리줄: 로고, 메뉴(761px 이상), 로그인 전이면 "로그인", 해·달 버튼, 전체 메뉴 버튼. 휴대폰에서는 메뉴가 빠지고 아래 탭이 대신한다. */
export function Header() {
  const current = usePathname(), me = useMaybeMe();
  return (
    <header className={s.top}>
      <Link href="/" className={s.brand}><Logo code={me?.avatar} /><Wordmark /></Link>
      <nav aria-label="주요 화면">
        {PLACES.map((p) => (
          <Link key={p.href} href={p.href} aria-current={isPlace(current, p.href) ? "page" : undefined}>{p.label}</Link>
        ))}
      </nav>
      {me ? null : <Link href="/login" className={s.login}>로그인</Link>}
      <ThemeToggle />
      <AllMenu />
    </header>
  );
}
