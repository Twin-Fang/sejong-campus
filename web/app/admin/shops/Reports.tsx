"use client";

import { Button, SegmentedControl, Table } from "@mantine/core";
import { useCallback, useState } from "react";
import { getAdminShopReports } from "@/lib/api";
import { AdminLink as Link } from "../AdminLink";
import { fullTime } from "../members/format";
import m from "../members/members.module.css";
import { PagedList } from "../members/PagedList";
import { ReporterLink } from "../reports/ReporterLink";
import { HOME, reasonLabel } from "./labels";

/** 가게 정보와 한 줄 평의 신고. 처리는 가게 화면에서 한다 */
export function Reports() {
  const [open, setOpen] = useState(true), load = useCallback((page: number) => getAdminShopReports(open, page), [open]);
  return (
    <>
      <SegmentedControl aria-label="처리했는지" my="md" value={open ? "open" : "done"} onChange={(next) => setOpen(next === "open")} data={[{ value: "open", label: "처리 전" }, { value: "done", label: "처리한 신고" }]} />
      <PagedList key={String(open)} load={load} unit="건" empty={open ? "모두 확인했어요" : "아직 비어 있어요"}>
        {(rows) => (
          <div className={m.scroll}>
            <Table className={m.table} verticalSpacing="sm" horizontalSpacing="xs" withTableBorder>
              <Table.Thead><Table.Tr>{["무엇", "까닭", "신고한 학생", open ? "신고한 때" : "처리한 때"].map((it) => <Table.Th key={it}>{it}</Table.Th>)}<Table.Th aria-label="할 일" /></Table.Tr></Table.Thead>
              <Table.Tbody>
                {rows.map((it) => (
                  <Table.Tr key={it.id}>
                    <Table.Td className={m.text}><strong>{it.shopName}</strong><br />{it.reviewId ? `한 줄 평: ${it.content}` : "가게 정보"}</Table.Td>
                    <Table.Td className={m.text}>{reasonLabel(it)}{it.detail ? <><br />{it.detail}</> : null}</Table.Td>
                    <Table.Td><ReporterLink reporter={it.reporter} /></Table.Td>
                    <Table.Td>{fullTime(it.handledAt ?? it.createdAt)}{it.handledBy ? <><br />{it.handledBy} 님</> : null}</Table.Td>
                    <Table.Td><Button component={Link} href={`${HOME}/${it.shopId}`} size="compact-md" variant="default">보러 가기</Button></Table.Td>
                  </Table.Tr>
                ))}
              </Table.Tbody>
            </Table>
          </div>
        )}
      </PagedList>
    </>
  );
}
