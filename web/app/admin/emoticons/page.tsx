"use client";

import { Button, SegmentedControl, Table } from "@mantine/core";
import { useCallback, useState } from "react";
import { Cover } from "@/components/emoticon/Cover";
import { getAdminEmoticonPacks, type EmoticonStatus } from "@/lib/api";
import { AdminLink as Link } from "../AdminLink";
import { fullTime } from "../members/format";
import s from "../members/members.module.css";
import { PagedList } from "../members/PagedList";

const TABS: { value: EmoticonStatus; label: string; empty: string }[] = [
  { value: "PENDING", label: "확인할 신청", empty: "확인할 신청을 모두 봤어요" }, { value: "APPROVED", label: "공개 중", empty: "공개한 이모티콘이 여기에 모여요" }, { value: "REJECTED", label: "돌려보낸 신청", empty: "돌려보낸 신청이 여기에 모여요" },
  { value: "CLOSED", label: "내린 이모티콘", empty: "내린 이모티콘이 여기에 모여요" }, { value: "BLOCKED", label: "막은 이모티콘", empty: "막은 이모티콘이 여기에 모여요" },
];

/** 이모티콘 신청과 묶음 목록. 승인, 고치기, 내리기, 막기는 묶음을 열어서 한다 */
export default function EmoticonsAdminPage() {
  const [status, setStatus] = useState<EmoticonStatus>("PENDING"), load = useCallback((page: number) => getAdminEmoticonPacks(status, page), [status]);
  return (
    <>
      <div className={s.head}><h1>이모티콘</h1><div className={s.acts}><Button component={Link} href="/admin/emoticons/new">이모티콘 만들기</Button></div></div>
      <div className={s.scroll}><SegmentedControl aria-label="상태" value={status} onChange={(next) => setStatus(next as EmoticonStatus)} data={TABS.map(({ value, label }) => ({ value, label }))} /></div>
      <PagedList key={status} load={load} unit="개" empty={TABS.find((it) => it.value === status)!.empty}>
        {(rows) => (
          <div className={s.scroll}>
            <Table className={s.table} verticalSpacing="sm" horizontalSpacing="lg" withTableBorder>
              <Table.Thead><Table.Tr><Table.Th>대표 그림</Table.Th><Table.Th>이모티콘</Table.Th><Table.Th>신청한 학생</Table.Th><Table.Th>받은 학생</Table.Th><Table.Th>신청과 처리</Table.Th></Table.Tr></Table.Thead>
              <Table.Tbody>
                {rows.map((it) => (
                  <Table.Tr key={it.id}>
                    <Table.Td w={96}><Cover url={it.emoticons[0]?.url} /></Table.Td>
                    <Table.Td className={s.text}><Link href={`/admin/emoticons/${it.id}`}>{it.name}</Link>{it.defaultPack ? " · 기본" : ""}<br />{it.maker} · 그림 {it.emoticons.length}개</Table.Td>
                    <Table.Td>{it.applicant ? <Link href={`/admin/members/${it.applicant.memberId}`}>{it.applicant.studentId} {it.applicant.name}</Link> : "–"}</Table.Td>
                    <Table.Td>{it.receivedCount.toLocaleString("ko-KR")}명</Table.Td>
                    <Table.Td>{fullTime(it.createdAt)} {it.applicant ? "신청" : "만듦"}{it.handledAt ? <><br />{fullTime(it.handledAt)} {it.handledBy ? `${it.handledBy} 님이 처리` : "만든 학생이 내림"}</> : null}</Table.Td>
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
