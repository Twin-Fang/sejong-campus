"use client";

import Link from "next/link";
import { usePathname } from "next/navigation";
import { currentFeature, FEATURE_GROUPS } from "./features";
import { Logo } from "./Logo";
import { Wordmark } from "./Wordmark";
import s from "./Footer.module.css";

/** 바닥줄: 로고, 한 줄 소개, 전체 메뉴와 같은 링크, 지도 자료 출처. 모든 화면에서 같은 모양이다. 아래에 붙는 버튼이나 입력칸이 있는 화면은 그쪽 CSS가 바닥줄 바깥을 비운다. */
export function Footer() {
  const current = currentFeature(usePathname());
  return (
    <footer className={s.foot}>
      <div>
        <span className={s.brand}><Logo /><Wordmark /></span>
        <p>세종대 교내 정보를 물어보면 근거와 함께 찾아 드려요.</p>
      </div>
      <nav aria-label="바닥 메뉴">
        {FEATURE_GROUPS.map((g) => (
          <section key={g.title}>
            <h3>{g.title}</h3>
            <ul>
              {g.items.map((f) => (
                <li key={f.href}><Link href={f.href} className="hit" aria-current={f.href === current ? "page" : undefined}>{f.label}</Link></li>
              ))}
            </ul>
          </section>
        ))}
      </nav>
      <p className={s.legal}><Link href="/privacy">개인정보처리방침</Link><Link href="/withdraw">탈퇴 안내</Link><Link href="/takedown">저작권 삭제 요청</Link></p>
      <small>지도 자료 © OpenStreetMap contributors</small>
    </footer>
  );
}
