"use client";

import { Button, SegmentedControl, Table } from "@mantine/core";
import { useCallback, useState } from "react";
import { adminFileUrl, getExamBlocks, handleExamBlock } from "@/lib/api";
import { toast, toastError } from "@/lib/toast";
import { refreshPending } from "../AdminNav";
import { fullTime } from "../members/format";
import s from "../members/members.module.css";
import { PagedList } from "../members/PagedList";
import { ReporterLink } from "../reports/ReporterLink";
import { useFail } from "../useLoad";
import { Material, Seller } from "./Material";

/** 이미 있는 족보를 다시 올리려다 막힌 기록. 파일에 구매 코드가 있으면 누가 언제 산 파일인지 보인다. */
export function Blocks() {
  const fail = useFail();
  const [handled, setHandled] = useState(false);
  const [busy, setBusy] = useState(false);
  const load = useCallback((page: number) => getExamBlocks(handled, page), [handled]);

  async function handle(id: string, allowed: boolean, reload: () => void) {
    setBusy(true);
    try {
      await handleExamBlock(id, allowed);
      toast(allowed ? "이 학생이 올릴 수 있게 했어요" : "막은 대로 뒀어요");
      reload();
      refreshPending();
    } catch (err) {
      const message = fail(err, "지금은 처리하지 못했어요. 잠시 뒤 다시 시도해 주세요.");
      if (message) toastError(message);
    } finally {
      setBusy(false);
    }
  }
  return (
    <>
      <div className={s.chips}><SegmentedControl aria-label="처리 상태" value={String(handled)} onChange={(next) => setHandled(next === "true")} data={[{ value: "false", label: "확인할 것" }, { value: "true", label: "처리한 것" }]} /></div>
      <PagedList key={String(handled)} load={load} unit="건" empty={handled ? "처리한 기록이 여기에 모여요" : "확인할 기록을 모두 봤어요"}>
        {(rows, reload) => (
          <div className={s.scroll}>
            <Table className={s.table} verticalSpacing="sm" horizontalSpacing="lg" withTableBorder>
              <Table.Thead><Table.Tr><Table.Th>올리려던 자료</Table.Th><Table.Th>찾은 방법</Table.Th><Table.Th>이미 있는 족보</Table.Th><Table.Th>처리</Table.Th></Table.Tr></Table.Thead>
              <Table.Tbody>
                {rows.map(({ block: b, source }) => (
                  <Table.Tr key={b.id}>
                    <Table.Td className={s.text}>
                      <strong>{b.courseName}</strong><br /><ReporterLink reporter={b.member} /><br />{fullTime(b.createdAt)}
                      {b.fileId ? <div><a href={adminFileUrl(`/api/admin/files/${b.fileId}/content`)} target="_blank" rel="noopener">{b.fileName}</a></div> : null}
                    </Table.Td>
                    <Table.Td className={s.text}>
                      {!b.hasCode ? "이미 있는 파일과 똑같아요" : b.buyer ? <><strong>구매 코드가 나왔어요</strong><br /><ReporterLink reporter={b.buyer} /> 님이<br />{fullTime(b.purchasedAt!)}에 산 파일이에요</> : <><strong>구매 코드가 나왔어요</strong><br />산 학생이 탈퇴해서 누구인지 알 수 없어요</>}
                    </Table.Td>
                    <Table.Td className={s.text}>{source ? <><Material of={source} /><Seller of={source} /></> : "구매 기록이 지워져서 찾지 못했어요"}</Table.Td>
                    <Table.Td>
                      {b.handledAt ? <>{b.allowed ? "올릴 수 있게 했어요" : "막은 대로 뒀어요"}<br />{b.handledBy} · {fullTime(b.handledAt)}</> : <>
                        <Button size="compact-md" mr={8} variant="default" disabled={busy} onClick={() => void handle(b.id, true, reload)}>문제없음</Button>
                        <Button size="compact-md" disabled={busy} onClick={() => void handle(b.id, false, reload)}>막은 대로 두기</Button>
                      </>}
                    </Table.Td>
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
