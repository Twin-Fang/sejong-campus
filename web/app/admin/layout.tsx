import type { Metadata } from "next";
import Link from "next/link";
import { Logo } from "@/components/Logo";
import { ThemeToggle } from "@/components/ThemeToggle";
import { Wordmark } from "@/components/Wordmark";
import s from "./admin.module.css";
import { LogoutButton } from "./LogoutButton";

export const metadata: Metadata = { title: "세종캠퍼스 관리자", robots: { index: false, follow: false } };

export default function AdminLayout({ children }: { children: React.ReactNode }) {
  return (
    <div className={s.shell}>
      <aside className={s.side}>
        <Link href="/" className={s.brand}><Logo /><Wordmark height={14} /><small>관리자</small></Link>
        <nav className={s.nav} aria-label="관리자 메뉴">
          <Link href="/admin/settings" aria-current="page">설정</Link>
        </nav>
        <LogoutButton />
      </aside>
      <div className={s.mode}><ThemeToggle /></div>
      <main className={s.main}>{children}</main>
    </div>
  );
}
