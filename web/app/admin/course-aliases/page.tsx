"use client";

import { Badge, Button, Table, TextInput } from "@mantine/core";
import { useCallback, useState } from "react";
import { getCourseAliases, type CourseAlias } from "@/lib/api";
import { fullTime } from "../members/format";
import s from "../members/members.module.css";
import { PagedList } from "../members/PagedList";
import { AliasForm } from "./AliasForm";

function AliasTable({ query }: { query: string }) {
  const [editing, setEditing] = useState<CourseAlias | null>(null);
  const load = useCallback((page: number) => getCourseAliases(query, page), [query]);
  return (
    <PagedList load={load} unit="과목" empty={query ? "다른 낱말로 검색해 보세요" : "서버가 과목의 별칭을 만들면 여기에 보여요"}>
      {(rows, reload) => (
        <div className={s.scroll}>
          <Table className={s.table} verticalSpacing="sm" horizontalSpacing="lg" withTableBorder>
            <Table.Thead><Table.Tr>{["과목", "별칭", "만든 곳", "바뀐 때", "관리"].map((x) => <Table.Th key={x}>{x}</Table.Th>)}</Table.Tr></Table.Thead>
            <Table.Tbody>
              {rows.map((it) => (
                <Table.Tr key={it.courseName}>
                  <Table.Td className={s.text}>{it.courseName}</Table.Td>
                  <Table.Td className={s.text}>{it.aliases.join(", ") || "–"}</Table.Td>
                  <Table.Td>{it.edited ? <Badge miw="max-content">직접 고침</Badge> : "AI"}</Table.Td>
                  <Table.Td>{fullTime(it.updatedAt)}</Table.Td>
                  <Table.Td><Button variant="default" size="compact-md" aria-label={`${it.courseName} 별칭 고치기`} onClick={() => setEditing(it)}>고치기</Button></Table.Td>
                </Table.Tr>
              ))}
            </Table.Tbody>
          </Table>
          {editing ? <AliasForm course={editing} onClose={() => setEditing(null)} onSaved={() => { setEditing(null); reload(); }} /> : null}
        </div>
      )}
    </PagedList>
  );
}

/** 학생이 과목을 영어 이름이나 줄임말로 찾을 때 쓰는 별칭. AI가 만든 것 가운데 틀린 것을 고친다. */
export default function CourseAliasesPage() {
  const [text, setText] = useState(""), [query, setQuery] = useState("");
  return (
    <>
      <p className={s.count}>학생이 영어 이름이나 줄임말로도 과목을 찾게 해요. 직접 고친 과목은 AI가 다시 바꾸지 않아요.</p>
      <form className={s.search} role="search" onSubmit={(e) => { e.preventDefault(); setQuery(text.trim()); }}>
        <TextInput type="search" aria-label="과목 별칭 검색" placeholder="과목 이름이나 별칭으로 검색해 보세요" value={text} onChange={(e) => setText(e.currentTarget.value)} />
        <Button type="submit">검색하기</Button>
      </form>
      {/* 검색어가 바뀌면 새로 만들어 첫 쪽부터 보이고, 앞 검색의 늦은 응답은 버린다 */}
      <AliasTable key={query} query={query} />
    </>
  );
}
