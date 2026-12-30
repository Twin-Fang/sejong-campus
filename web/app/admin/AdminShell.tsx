"use client";

import { AppShell, Burger } from "@mantine/core";
import Link from "next/link";
import { usePathname } from "next/navigation";
import { useEffect, useRef, useState, type ReactNode } from "react";
import { Logo } from "@/components/Logo";
import { StateScreen } from "@/components/state/StateScreen";
import ui from "@/components/ui.module.css";
import { Wordmark } from "@/components/Wordmark";
import { getAdminMe } from "@/lib/api";
import { reloadAfterSignOut } from "@/lib/signOut";
import s from "./admin.module.css";
import { AdminMeContext } from "./adminMe";
import { AdminNav, canOpen, isCurrent, MENU } from "./AdminNav";
import { LogoutButton } from "./LogoutButton";
import { useLoad } from "./useLoad";

/** 열 수 없는 화면은 없는 주소와 똑같이 보인다 */
const Missing = () => <StateScreen art="lost" title="화면을 찾지 못했어요" desc="주소를 다시 확인하거나 대시보드에서 시작해 보세요." main={<Link href="/admin" className={`${ui.btn} ${ui.main}`}>대시보드로 가기</Link>} />;

export function AdminShell({ children }: { children: ReactNode }) {
  const path = usePathname();
  const [opened, setOpened] = useState(false);
  const { data: me, error, reload } = useLoad(getAdminMe);
  // 권한이 바뀌면 다음 화면으로 옮길 때 메뉴에 반영한다
  const lastPath = useRef(path);
  useEffect(() => { if (lastPath.current !== path) { lastPath.current = path; void reload(); } }, [path, reload]);
  const open = canOpen(me, path);
  useEffect(reloadAfterSignOut, []);
  const title = MENU.flatMap((g) => g.items).find((m) => isCurrent(m.href, path))?.label;
  return (
    <AdminMeContext value={me}>
      <AppShell layout="alt" zIndex={10} header={{ height: 56 }} navbar={{ width: 232, breakpoint: "sm", collapsed: { mobile: !opened } }} padding={{ base: 16, sm: 24 }}>
        <AppShell.Header className={s.header}>
          <Burger opened={opened} onClick={() => setOpened(!opened)} hiddenFrom="sm" size="sm" aria-label="메뉴 열기" />
          <strong className={s.where}>{me && open ? title : null}</strong>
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
        <AppShell.Main className={s.main}>{!me ? <p role={error ? "alert" : "status"}>{error || "불러오고 있어요"}</p> : open ? children : <Missing />}</AppShell.Main>
      </AppShell>
    </AdminMeContext>
  );
}
