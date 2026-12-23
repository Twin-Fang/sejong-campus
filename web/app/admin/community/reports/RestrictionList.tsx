"use client";

import { Button, Table } from "@mantine/core";
import { useState } from "react";
import { getRestrictions, liftRestriction } from "@/lib/api";
import { toast } from "@/lib/toast";
import s from "../../notices/review.module.css";
import { formatTime } from "../../settings/formatTime";
import { useFail, useLoad } from "../../useLoad";
import c from "../community.module.css";

export function RestrictionList() {
  const { data, error, reload } = useLoad(getRestrictions);
  const fail = useFail();
  const [busy, setBusy] = useState(false);

  async function lift(id: string) {
    setBusy(true);
    try {
      await liftRestriction(id);
      toast("이용 제한을 풀었어요");
    } catch (err) {
      const message = fail(err, "지금은 풀지 못했어요. 잠시 뒤 다시 시도해 주세요.");
      if (message) toast(message);
    }
    await reload();
    setBusy(false);
  }

  if (error) return <div className={s.empty} role="alert"><p>{error}</p><Button variant="default" onClick={() => void reload()}>다시 시도하기</Button></div>;
  if (!data) return <p role="status">불러오고 있어요</p>;
  if (!data.length) return <p className={s.empty}>이용 제한 중인 학생이 여기에 모여요</p>;
  return (
    <Table className={c.table} verticalSpacing="sm">
      <Table.Thead><Table.Tr><Table.Th>학생</Table.Th><Table.Th>언제까지</Table.Th><Table.Th>제한한 관리자</Table.Th><Table.Th>관리</Table.Th></Table.Tr></Table.Thead>
      <Table.Tbody>
        {data.map((r) => (
          <Table.Tr key={r.id}>
            <Table.Td><strong>{r.studentId} {r.name ?? "(탈퇴한 학생)"}</strong></Table.Td>
            <Table.Td>{formatTime(r.restrictedUntil)}까지</Table.Td>
            <Table.Td>{r.createdBy} 님 · {formatTime(r.createdAt)}</Table.Td>
            <Table.Td><Button variant="default" size="compact-md" disabled={busy} onClick={() => void lift(r.id)}>제한 풀기</Button></Table.Td>
          </Table.Tr>
        ))}
      </Table.Tbody>
    </Table>
  );
}
