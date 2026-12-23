import { Paper, Table } from "@mantine/core";
import type { ReactNode } from "react";
import type { Academic, Graduation } from "@/lib/api";
import { fullTime } from "../format";
import s from "../members.module.css";
import { Facts } from "./Facts";

type Cell = string | number | null;
const STATE = { DONE: "들었어요", TAKING: "듣고 있어요", NOT_TAKEN: "아직 듣기 전" };

function DataTable({ title, head, rows, children }: { title: string; head: string[]; rows: Cell[][]; children?: ReactNode }) {
  return (
    <Paper withBorder component="section" className={s.panel}>
      <h2>{title}</h2>
      {children}
      <div className={s.scroll}>
        <Table className={s.table}>
          <Table.Thead><Table.Tr>{head.map((x) => <Table.Th key={x}>{x}</Table.Th>)}</Table.Tr></Table.Thead>
          <Table.Tbody>{rows.map((row, i) => <Table.Tr key={i}>{row.map((x, j) => <Table.Td key={j}>{x ?? "–"}</Table.Td>)}</Table.Tr>)}</Table.Tbody>
        </Table>
      </div>
    </Paper>
  );
}
function GraduationTables({ graduation: g }: { graduation: Graduation }) {
  return (
    <>
      <DataTable title="졸업 학점" head={["구분", "기준", "취득", "부족"]} rows={g.credits.map((c) => [c.name, c.required, c.earned, c.lacking])}>
        <Facts items={g.certifications.map((c) => [c.name, c.status])} />
      </DataTable>
      <DataTable title="필수 과목" head={["구분", "과목", "상태"]} rows={g.requiredGroups.flatMap((r) => r.courses.map((c) => [`${r.category} (${r.requiredCount}개)`, c.name, STATE[c.state]]))} />
    </>
  );
}

export function AcademicPanel({ academic }: { academic: Academic }) {
  const r = academic.result;
  if (!r) return <p className={s.empty}>{academic.consented ? "동의했고 아직 성적을 받기 전이에요" : "학생이 동의하면 보여요"}</p>;
  return (
    <>
      <Paper withBorder component="section" className={s.panel}>
        <h2>성적 요약</h2>
        <Facts items={[["전체 평점", r.summary.averageGrade], ["전공 평점", r.summary.majorAverageGrade], ["취득 학점", r.summary.earnedCredits], ["전공 학점", r.summary.majorCredits], ["교양 학점", r.summary.generalCredits]]} />
        <p className={s.meta}>{fullTime(r.fetchedAt)}에 받았어요</p>
      </Paper>
      <DataTable title={`${r.currentTerm.year}년 ${r.currentTerm.name} 시간표`} head={["과목", "이수구분", "학점", "시간", "교수"]}
        rows={r.currentCourses.map((c) => [c.name, c.category, c.credits, c.slots.map((x) => `${x.day} ${x.start}~${x.end}${x.room ? ` ${x.room}` : ""}`).join(", ") || null, [...new Set(c.slots.map((x) => x.professor).filter(Boolean))].join(", ") || null])} />
      {r.graduation ? <GraduationTables graduation={r.graduation} /> : null}
      {r.semesters.map((x) => (
        <DataTable key={`${x.term.year}-${x.term.code}`} title={`${x.term.year}년 ${x.term.name} · 평점 ${x.averageGrade ?? "–"} · ${x.credits}학점`} head={["과목", "이수구분", "학점", "성적"]}
          rows={x.courses.map((c) => [c.name, c.category, c.credits, c.grade])} />
      ))}
    </>
  );
}
