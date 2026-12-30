"use client";

import { Button, SegmentedControl, Table } from "@mantine/core";
import { useCallback, useState } from "react";
import { Poster } from "@/components/studentNews/Poster";
import { adminStudentNewsPosterUrl, getAdminStudentNewsList, getStudentNewsCounts, type StudentNewsTab } from "@/lib/api";
import { hostName, kindLabel, periodText } from "@/lib/studentNews";
import { AdminLink as Link } from "../AdminLink";
import { when } from "../kstInput";
import m from "../members/members.module.css";
import { PagedList } from "../members/PagedList";
import { useLoad } from "../useLoad";
import { contentOf, HOME, StateBadge } from "./parts";
import s from "./studentNews.module.css";

const TABS: { value: StudentNewsTab; label: string }[] = [
  { value: "PENDING", label: "확인할 신청" }, { value: "LIVE", label: "올라간 소식" }, { value: "REJECTED", label: "돌려보낸 신청" }, { value: "ENDED", label: "끝난 소식" }, { value: "REMOVED", label: "내린 것과 지운 것" },
];

/** 학생 소식의 신청을 확인하고 올라간 소식을 관리한다 */
export default function StudentNewsAdminPage() {
  const [tab, setTab] = useState<StudentNewsTab>("PENDING"), { data: counts } = useLoad(getStudentNewsCounts), load = useCallback((page: number) => getAdminStudentNewsList(tab, page), [tab]);
  return (
    <>
      <div className={s.bar}>
        <SegmentedControl aria-label="상태" value={tab} onChange={(next) => setTab(next as StudentNewsTab)} data={TABS.map(({ value, label }) => ({ value, label: counts ? `${label} ${counts[value]}` : label }))} />
        <Button component={Link} href={`${HOME}/new`}>소식 만들기</Button>
      </div>
      <PagedList key={tab} load={load} unit="개" empty={tab === "PENDING" ? "모두 확인했어요" : "아직 비어 있어요"}>
        {(rows) => (
          <div className={m.scroll}>
            <Table className={m.table} verticalSpacing="sm" horizontalSpacing="xs" withTableBorder>
              <Table.Thead><Table.Tr>{["포스터", "제목", "올린 이름", "기간과 장소", tab === "REMOVED" ? "까닭" : "신청한 때", "상태"].map((it) => <Table.Th key={it}>{it}</Table.Th>)}<Table.Th aria-label="할 일" /></Table.Tr></Table.Thead>
              <Table.Tbody>
                {rows.map((it) => {
                  const { news, reason } = it.detail, shown = contentOf(it), why = it.deletedAt ? it.deleteReason : reason;
                  return (
                    <Table.Tr key={news.id}>
                      <Table.Td><div className={s.thumb}><Poster src={adminStudentNewsPosterUrl(news.id, shown.posterIds[0])} alt="" /></div></Table.Td>
                      <Table.Td className={m.text}><strong>{shown.title}</strong><br />{kindLabel(shown.kind)}</Table.Td>
                      <Table.Td>{news.host.club?.name ?? news.host.group?.name ?? news.host.member?.name ?? hostName(news.host)}{it.applicant ? <><br />{it.applicant.studentId} {it.applicant.name}</> : null}</Table.Td>
                      <Table.Td className={m.text}>{periodText(shown)}<br />{shown.place ?? "장소를 적지 않았어요"}</Table.Td>
                      <Table.Td className={tab === "REMOVED" ? m.text : undefined}>{tab === "REMOVED" ? why ?? (it.deletedAt ? "올린 학생이 지웠어요" : "올린 학생이 내렸어요") : when(it.appliedAt)}</Table.Td>
                      <Table.Td><StateBadge it={it} />{it.openReports ? <><br />신고 {it.openReports}건</> : null}</Table.Td>
                      <Table.Td><Button component={Link} href={`${HOME}/${news.id}`} size="compact-md" variant="default">{tab === "PENDING" ? "확인하기" : "자세히 보기"}</Button></Table.Td>
                    </Table.Tr>
                  );
                })}
              </Table.Tbody>
            </Table>
          </div>
        )}
      </PagedList>
    </>
  );
}
