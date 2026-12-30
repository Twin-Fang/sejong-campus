"use client";

import { Button, Paper, Tabs } from "@mantine/core";
import { useParams, useRouter, useSearchParams } from "next/navigation";
import { Suspense, useCallback, type ComponentType } from "react";
import { getAdminClub } from "@/lib/api";
import { divisionLabel, kindLabel } from "@/lib/club";
import { AdminLink as Link } from "../../AdminLink";
import s from "../../members/members.module.css";
import { useLoad } from "../../useLoad";
import { Events } from "./Events";
import { Managers } from "./Managers";
import { Notices } from "./Notices";
import type { TabProps } from "./parts";
import { Polls } from "./Polls";
import { Posts } from "./Posts";
import { Recruits } from "./Recruits";
import { Roster } from "./Roster";

const TABS: [value: string, label: string, Content: ComponentType<TabProps>][] = [
  ["roster", "부원과 명부", Roster], ["managers", "운영진과 초대 링크", Managers], ["notices", "공지", Notices], ["events", "행사", Events], ["polls", "투표", Polls], ["recruits", "모집과 지원서", Recruits], ["posts", "글", Posts],
];

/** 동아리 하나의 운영. 고른 탭과 열어 본 것은 주소에 둔다 */
function ClubAdmin() {
  const { id } = useParams<{ id: string }>(), router = useRouter(), params = useSearchParams(), tab = TABS.find(([value]) => value === params.get("tab"))?.[0] ?? TABS[0][0], item = params.get("item");
  const { data: club, error, reload } = useLoad(useCallback(() => getAdminClub(id), [id]));
  const go = (next: string, opened?: string | null) => router.push(`/admin/clubs/${id}?tab=${next}${opened ? `&item=${opened}` : ""}`, { scroll: false });
  if (error && !club) return <div role="alert"><p>{error}</p><Button component={Link} href="/admin/clubs" variant="default">동아리 목록으로</Button></div>;
  if (!club) return <p role="status">불러오고 있어요</p>;
  const { name, division, kind } = club.club;
  return (
    <>
      <Link href="/admin/clubs" className={s.back}>동아리 목록으로</Link>
      <div className={s.head}><h1>{name}</h1><span>{divisionLabel(division)} · {kindLabel(kind)}</span><div className={s.acts}><Button component={Link} href={`/clubs/${id}`} variant="default">학생이 보는 화면</Button></div></div>
      {club.managers.some((it) => it.grade === "PRESIDENT") ? null : (
        <Paper withBorder className={s.panel} role="status" mb="md">
          <strong>회장이 없어요. 운영진에서 정해 주세요.</strong>
          {tab === "managers" ? null : <div className={s.buttons}><Button onClick={() => go("managers")}>운영진 보기</Button></div>}
        </Paper>
      )}
      <Tabs value={tab} onChange={(next) => { if (next) go(next); }} keepMounted={false}>
        <Tabs.List>{TABS.map(([value, label]) => <Tabs.Tab key={value} value={value}>{label}</Tabs.Tab>)}</Tabs.List>
        {TABS.map(([value, , Content]) => <Tabs.Panel key={value} value={value} pt="md"><Content club={club} reload={reload} item={item} open={(next) => go(value, next)} /></Tabs.Panel>)}
      </Tabs>
    </>
  );
}

export default function ClubAdminPage() {
  return <Suspense><ClubAdmin /></Suspense>;
}
