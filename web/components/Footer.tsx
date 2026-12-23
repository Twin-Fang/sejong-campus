"use client";

import Link from "next/link";
import { usePathname } from "next/navigation";
import { Logo } from "./Logo";
import { PLACES } from "./Nav";
import { Wordmark } from "./Wordmark";
import s from "./Footer.module.css";

/** 바닥줄: 로고, 한 줄 소개, 화면 링크, 지도 자료 출처. 화면을 가득 쓰는 질문 답변, 관심 지도, 내 지식, 커뮤니티에서는 그리지 않는다. */
export function Footer() {
  const path = usePathname();
  if (path.startsWith("/search") || path.startsWith("/map") || path.startsWith("/knowledge") || path.startsWith("/community")) return null;
  return (
    // 홈은 휴대폰에서 질문창이 아래에 붙어 있어 그만큼 더 비운다
    <footer className={s.foot} data-dock={path === "/" ? "" : undefined}>
      <div>
        <span className={s.brand}><Logo /><Wordmark /></span>
        <p>세종대 교내 정보를 물어보면 근거와 함께 찾아 드려요.</p>
      </div>
      <nav aria-label="바닥 메뉴">
        {PLACES.map((p) => <Link key={p.href} href={p.href}>{p.label}</Link>)}
        <Link href="/takedown">저작권 삭제 요청</Link>
      </nav>
      <p className={s.legal}><Link href="/privacy">개인정보처리방침</Link><Link href="/withdraw">탈퇴 안내</Link></p>
      <small>지도 자료 © OpenStreetMap contributors</small>
    </footer>
  );
}
