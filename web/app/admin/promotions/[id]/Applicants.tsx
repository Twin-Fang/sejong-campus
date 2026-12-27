import { Button, Paper, Table } from "@mantine/core";
import { useState } from "react";
import { getPromotionApplicants } from "@/lib/api";
import { when } from "../../kstInput";
import { PagedList } from "../../members/PagedList";

/** 응모한 학생. 열어 볼 때만 받는다 */
export function Applicants({ id, total }: { id: string; total: number }) {
  const [open, setOpen] = useState(false), [load] = useState(() => (page: number) => getPromotionApplicants(id, page));
  return (
    <Paper withBorder p="lg">
      <h3 style={{ margin: 0 }}>응모한 학생 {total}명</h3>
      {open ? (
        <PagedList load={load} unit="명" empty="응모한 기록은 받는 기한이 지나고 90일 뒤에 지워요">
          {(rows) => <Table><Table.Thead><Table.Tr><Table.Th>학번</Table.Th><Table.Th>이름</Table.Th><Table.Th>응모한 때</Table.Th></Table.Tr></Table.Thead><Table.Tbody>{rows.map((it) => <Table.Tr key={it.studentId}><Table.Td>{it.studentId}</Table.Td><Table.Td>{it.name}</Table.Td><Table.Td>{when(it.appliedAt)}</Table.Td></Table.Tr>)}</Table.Tbody></Table>}
        </PagedList>
      ) : <Button mt="sm" variant="default" onClick={() => setOpen(true)}>응모한 학생 보기</Button>}
    </Paper>
  );
}
