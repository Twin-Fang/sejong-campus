"use client";

import { Badge, Button, Group, Stack, Table } from "@mantine/core";
import { useRouter } from "next/navigation";
import { useState } from "react";
import { OfficialLogo } from "@/components/official/OfficialLogo";
import { getAdminOfficials } from "@/lib/api";
import { AdminLink as Link } from "../AdminLink";
import s from "../members/members.module.css";
import { useLoad } from "../useLoad";
import { AccountForm } from "./AccountForm";
import { kindLabel, stateOf } from "./labels";

/** 단체의 이름으로 글과 스토리를 올리는 계정 */
export default function AccountsPage() {
  const router = useRouter(), { data, error, reload } = useLoad(getAdminOfficials), [creating, setCreating] = useState(false);
  if (creating) return <AccountForm onClose={() => setCreating(false)} onDone={(id) => router.push(`/admin/accounts/${id}`)} />;
  return (
    <Stack>
      <p>단체 이름으로 글과 스토리를 올리는 계정이에요. 동아리 계정은 동아리가 생기면 저절로 생기고, 그 밖의 단체는 여기서 만들어요. 여기서 만든 단체는 행사도 올릴 수 있어요.</p>
      <Group><Button onClick={() => setCreating(true)}>단체 만들기</Button></Group>
      {error ? <div role="alert"><p>{error}</p><Button variant="default" onClick={() => void reload()}>다시 시도하기</Button></div> : !data ? <p role="status">불러오고 있어요</p> : (
        <div className={s.scroll}>
          <Table className={s.table} verticalSpacing="sm" horizontalSpacing="lg" withTableBorder>
            <Table.Thead><Table.Tr>{["단체", "대표나 회장", "운영자", "팔로워", "신고", "상태"].map((it) => <Table.Th key={it}>{it}</Table.Th>)}</Table.Tr></Table.Thead>
            <Table.Tbody>
              {data.map((it) => {
                const leader = it.operators.find(({ role }) => role === "LEADER" || role === "PRESIDENT"), state = stateOf(it);
                return (
                  <Table.Tr key={it.id}>
                    <Table.Td><Group wrap="nowrap" gap="sm"><OfficialLogo name={it.name} url={it.logoUrl} size={40} /><div><Link href={`/admin/accounts/${it.id}`}>{it.name}</Link><br /><small>{kindLabel(it.kind)}</small></div></Group></Table.Td>
                    <Table.Td>{leader ? <>{leader.name}<br /><small>{leader.studentId}</small></> : "없어요"}</Table.Td>
                    <Table.Td>{it.operators.length - Number(!!leader)}명</Table.Td>
                    <Table.Td>{it.followerCount.toLocaleString("ko-KR")}</Table.Td>
                    <Table.Td>{it.reportCount ? <Badge>{it.reportCount}건</Badge> : "없어요"}</Table.Td>
                    <Table.Td><Badge variant="light" color={state.color}>{state.label}</Badge></Table.Td>
                  </Table.Tr>
                );
              })}
            </Table.Tbody>
          </Table>
        </div>
      )}
    </Stack>
  );
}
