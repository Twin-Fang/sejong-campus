"use client";

import { Button, Select, Table, Tabs } from "@mantine/core";
import { useState } from "react";
import { getSettings, type Setting } from "@/lib/api";
import { toast } from "@/lib/toast";
import { number } from "../credits/HistoryTable";
import { useLoad } from "../useLoad";
import { SettingRow } from "./SettingRow";
import s from "./settings.module.css";

const EXAM_AMOUNTS = ["credit.exam-price", "credit.exam-seller-amount", "credit.exam-like-amount"];

export default function SettingsPage() {
  const { data: settings, setData, error, reload } = useLoad(getSettings);
  const [tab, setTab] = useState<string | null>(null);

  if (error) return <div role="alert"><p>{error}</p><Button variant="default" onClick={() => void reload()}>다시 시도하기</Button></div>;
  if (!settings) return <p role="status">불러오고 있어요</p>;

  const groups = [...new Set(settings.map((x) => x.group))];
  // 서버도 같은 것을 막는다. 여기서는 저장을 누르기 전에 까닭을 알려 준다
  function blocked(key: string, next: string) {
    const find = (it: string) => settings!.find((x) => x.key === it);
    if (key === "charge.enabled" && next === "true" && !(find("charge.client-key")?.value && find("charge.secret-key")?.configured)) return "토스페이먼츠 키 두 개를 먼저 저장하면 충전을 켤 수 있어요.";
    if (key === "charge.client-key" && !next.trim() && find("charge.enabled")?.value === "true") return "충전을 먼저 끄면 키를 지울 수 있어요.";
    const examAmount = (it: string) => Number(key === it ? next : find(it)?.value ?? 0);
    const price = examAmount("credit.exam-price"), sale = examAmount("credit.exam-seller-amount"), like = examAmount("credit.exam-like-amount");
    if (EXAM_AMOUNTS.includes(key) && next && sale + like > price) {
      return `판매자 적립(${number(sale)})과 좋아요 보상(${number(like)})을 더하면 족보 가격(${number(price)})보다 커요. ${key === "credit.exam-price" ? "두 보상을 먼저 낮춰 주세요." : "가격을 먼저 올려 주세요."}`;
    }
    return "";
  }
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
            <Table.Tbody>{settings.filter((x) => x.group === group).map((x) => <SettingRow key={x.key} setting={x} blocked={blocked} onSaved={saved} />)}</Table.Tbody>
          </Table>
        </Tabs.Panel>
      ))}
    </Tabs>
  );
}
