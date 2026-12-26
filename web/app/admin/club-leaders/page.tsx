"use client";

import { Tabs } from "@mantine/core";
import { useRouter, useSearchParams } from "next/navigation";
import { Suspense } from "react";
import { Guides } from "./Guides";
import { Rooms } from "./Rooms";

const TABS = [["guides", "안내", Guides], ["rooms", "채팅방", Rooms]] as const;

/** 동아리 회장단에게 안내를 보내고 이야기한다. 고른 탭과 열어 본 것은 주소에 둔다 */
function ClubLeaders() {
  const router = useRouter(), params = useSearchParams(), tab = TABS.find(([value]) => value === params.get("tab"))?.[0] ?? "guides", item = params.get("item");
  const go = (next: string, opened?: string | null) => router.push(`/admin/club-leaders?tab=${next}${opened ? `&item=${opened}` : ""}`, { scroll: false });
  return (
    <Tabs value={tab} onChange={(next) => { if (next) go(next); }} keepMounted={false}>
      <Tabs.List>{TABS.map(([value, label]) => <Tabs.Tab key={value} value={value}>{label}</Tabs.Tab>)}</Tabs.List>
      {TABS.map(([value, , Content]) => <Tabs.Panel key={value} value={value} pt="md"><Content item={item} open={(next) => go(value, next)} /></Tabs.Panel>)}
    </Tabs>
  );
}

export default function ClubLeadersPage() {
  return <Suspense><ClubLeaders /></Suspense>;
}
