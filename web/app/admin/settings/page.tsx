"use client";

import { Button, Select, Table, Tabs } from "@mantine/core";
import { useState } from "react";
import { getSettings, type Setting } from "@/lib/api";
import { toast } from "@/lib/toast";
import { useLoad } from "../useLoad";
import { SettingRow } from "./SettingRow";
import s from "./settings.module.css";

export default function SettingsPage() {
  const { data: settings, setData, error, reload } = useLoad(getSettings);
  const [tab, setTab] = useState<string | null>(null);

  if (error) return <div role="alert"><p>{error}</p><Button variant="default" onClick={() => void reload()}>다시 시도하기</Button></div>;
  if (!settings) return <p role="status">불러오고 있어요</p>;

  const groups = [...new Set(settings.map((x) => x.group))];
  function saved(changed: Setting, done: string) {
    setData((now) => now!.map((x) => (x.key === changed.key ? changed : x)));
    toast(`${changed.label}: ${done}`);
  }
  function jump(key: string | null) {
    const target = settings!.find((x) => x.key === key);
    if (!target) return;
    setTab(target.group);
    // 고른 탭이 화면에 나온 뒤에 옮긴다
    setTimeout(() => document.getElementById(`setting-${target.key}`)?.querySelector<HTMLElement>("input, button")?.focus());
  }

  return (
    <Tabs value={tab ?? groups[0]} onChange={setTab}>
      <div className={s.top}>
        <Tabs.List className={s.tabs}>{groups.map((g) => <Tabs.Tab key={g} value={g}>{g}</Tabs.Tab>)}</Tabs.List>
        <Select className={s.find} searchable value={null} onChange={jump} aria-label="설정 찾기" placeholder="설정 찾기" nothingFoundMessage="다른 낱말로 검색해 보세요"
          data={groups.map((group) => ({ group, items: settings.filter((x) => x.group === group).map((x) => ({ value: x.key, label: x.label })) }))} />
      </div>
      {groups.map((group) => (
        <Tabs.Panel key={group} value={group}>
          <Table className={s.table} verticalSpacing="md" horizontalSpacing="lg" withTableBorder>
            <Table.Thead><Table.Tr><Table.Th>설정</Table.Th><Table.Th>값</Table.Th><Table.Th>상태</Table.Th></Table.Tr></Table.Thead>
            <Table.Tbody>{settings.filter((x) => x.group === group).map((x) => <SettingRow key={x.key} setting={x} onSaved={saved} />)}</Table.Tbody>
          </Table>
        </Tabs.Panel>
      ))}
    </Tabs>
  );
}
