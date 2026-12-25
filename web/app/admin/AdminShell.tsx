"use client";

import { AppShell, Burger } from "@mantine/core";
import Link from "next/link";
import { usePathname } from "next/navigation";
import { useEffect, useState, type ReactNode } from "react";
import { Logo } from "@/components/Logo";
import { Wordmark } from "@/components/Wordmark";
import { getAdminMe } from "@/lib/api";
import { reloadAfterSignOut } from "@/lib/signOut";
import s from "./admin.module.css";
import { AdminNav, isCurrent, MENU } from "./AdminNav";
import { LogoutButton } from "./LogoutButton";
import { useLoad } from "./useLoad";

export function AdminShell({ children }: { children: ReactNode }) {
  const path = usePathname();
  const [opened, setOpened] = useState(false);
  const { data: me } = useLoad(getAdminMe);
  useEffect(reloadAfterSignOut, []);
  const title = MENU.flatMap((g) => g.items).find((m) => isCurrent(m.href, path))?.label;
  return (
    <AppShell layout="alt" zIndex={10} header={{ height: 56 }} navbar={{ width: 232, breakpoint: "sm", collapsed: { mobile: !opened } }} padding={{ base: 16, sm: 24 }}>
      <AppShell.Header className={s.header}>
        <Burger opened={opened} onClick={() => setOpened(!opened)} hiddenFrom="sm" size="sm" aria-label="메뉴 열기" />
        <strong className={s.where}>{title}</strong>
        {me ? <span className={s.who}>{me.username} 님</span> : null}
        <LogoutButton />
      </AppShell.Header>
      <AppShell.Navbar className={s.side}>
        <div className={s.brand}>
          <Link href="/"><Logo /><Wordmark height={14} /></Link>
          <Burger opened={opened} onClick={() => setOpened(false)} hiddenFrom="sm" size="sm" aria-label="메뉴 닫기" />
        </div>
        <AdminNav onMove={() => setOpened(false)} />
      </AppShell.Navbar>
      <AppShell.Main className={s.main}>{children}</AppShell.Main>
    </AppShell>
  );
}
