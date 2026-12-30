"use client";

import { Button, Modal, SegmentedControl, Table } from "@mantine/core";
import { useRouter, useSearchParams } from "next/navigation";
import { Suspense, useCallback, useState } from "react";
import { getAdminExams, moderateExam, type AdminExam } from "@/lib/api";
import { toast, toastError } from "@/lib/toast";
import { useAdmin } from "../adminMe";
import { fullTime } from "../members/format";
import s from "../members/members.module.css";
import { PagedList } from "../members/PagedList";
import { refreshPending } from "../AdminNav";
import { ReporterLink } from "../reports/ReporterLink";
import { useFail } from "../useLoad";
import { Blocks } from "./Blocks";
import { Material, Seller } from "./Material";
import { Refunds } from "./Refunds";
import { Similarities } from "./Similarities";

type Action = "HIDE" | "RESTORE" | "REMOVE";
const DONE: Record<Action, string> = { HIDE: "자료를 숨겼어요", RESTORE: "자료를 다시 보이게 했어요", REMOVE: "삭제를 확정하고 환불했어요" };

const TABS = [{ value: "open", label: "확인할 자료" }, { value: "refunds", label: "환불 요청" }, { value: "blocks", label: "막은 자료" }, { value: "similar", label: "비슷한 자료" }, { value: "removed", label: "삭제한 자료" }];

/** 족보의 신고와 저작권 삭제 요청, 다시 올린 자료. 삭제를 확정하면 환불하므로 되돌릴 수 없다. */
function ExamReports() {
  const fail = useFail();
  const asked = useSearchParams().get("tab"), router = useRouter(), { can } = useAdmin();
  const tabs = TABS.filter((it) => can(it.value === "refunds" ? "EXAM_REFUND" : "EXAM_REPORT")), tab = (tabs.find((it) => it.value === asked) ?? tabs[0]).value;
  const removed = tab === "removed";
  const [busy, setBusy] = useState(false);
  const [asking, setAsking] = useState<{ id: string; name: string; reload: () => void } | null>(null);
  const load = useCallback((page: number) => getAdminExams(removed, page), [removed]);

  async function act(id: string, action: Action, reload: () => void) {
    setBusy(true);
    try {
      await moderateExam(id, action);
      toast(DONE[action]);
      setAsking(null);
      reload();
      refreshPending();
    } catch (err) {
      const message = fail(err, "지금은 처리하지 못했어요. 잠시 뒤 다시 시도해 주세요.");
      if (message) toastError(message);
    } finally {
      setBusy(false);
    }
  }
  const actions = ({ exam }: AdminExam, reload: () => void) => (
    <>
      {exam.hidden ? null : <Button size="compact-md" mr={8} variant="default" disabled={busy} onClick={() => void act(exam.id, "HIDE", reload)}>숨기기</Button>}
      <Button size="compact-md" mr={8} variant="default" disabled={busy} onClick={() => void act(exam.id, "RESTORE", reload)}>문제없음</Button>
      <Button size="compact-md" disabled={busy} onClick={() => setAsking({ id: exam.id, name: exam.courseName, reload })}>삭제 확정</Button>
    </>
  );
  return (
    <>
      <SegmentedControl aria-label="족보에서 볼 것" value={tab} onChange={(next) => router.replace(`/admin/exams?tab=${next}`)} data={tabs} />
      {tab === "refunds" ? <Refunds /> : tab === "blocks" ? <Blocks /> : tab === "similar" ? <Similarities onRemove={(exam, reload) => setAsking({ id: exam.id, name: exam.courseName, reload })} /> : <PagedList key={String(removed)} load={load} unit="건" empty={removed ? "삭제를 확정한 자료가 여기에 모여요" : "확인할 자료를 모두 봤어요"}>
        {(rows, reload) => (
          <div className={s.scroll}>
            <Table className={s.table} verticalSpacing="sm" horizontalSpacing="lg" withTableBorder>
              <Table.Thead><Table.Tr><Table.Th>자료</Table.Th><Table.Th>판매자</Table.Th><Table.Th>신고와 삭제 요청</Table.Th><Table.Th>처리</Table.Th></Table.Tr></Table.Thead>
              <Table.Tbody>
                {rows.map((x) => (
                  <Table.Tr key={x.exam.id}>
                    <Table.Td className={s.text}><Material of={x} /></Table.Td>
                    <Table.Td><Seller of={x} /></Table.Td>
                    <Table.Td className={s.text}>
                      {x.takedowns.map((t, i) => <div key={i}><strong>저작권 삭제 요청</strong> {fullTime(t.createdAt)}<br />{t.name} · {t.email}<br />{t.reason}</div>)}
                      {x.reports.map((r, i) => <div key={i}>{r.reason} · <ReporterLink reporter={r.reporter} /></div>)}
                    </Table.Td>
                    <Table.Td>{x.removedAt ? <>{fullTime(x.removedAt)}<br />{x.handledBy} 님이 확정했어요</> : <>{x.exam.hidden ? <p>숨겨 뒀어요</p> : null}{actions(x, reload)}</>}</Table.Td>
                  </Table.Tr>
                ))}
              </Table.Tbody>
            </Table>
          </div>
        )}
      </PagedList>}
      <Modal opened={!!asking} onClose={() => setAsking(null)} title={`${asking?.name ?? ""} 자료 삭제를 확정할까요?`} centered closeButtonProps={{ "aria-label": "닫기" }}>
        <p>환불 기간 안에 산 학생에게 크레딧을 돌려주고, 판매자가 번 크레딧을 회수해요. 모자란 만큼은 다음 판매 크레딧에서 빼요. 확정하면 되돌릴 수 없어요.</p>
        <div className={s.confirm}>
          <Button variant="default" onClick={() => setAsking(null)}>닫기</Button>
          <Button loading={busy} onClick={() => { if (asking) void act(asking.id, "REMOVE", asking.reload); }}>삭제 확정하기</Button>
        </div>
      </Modal>
    </>
  );
}

export default function ExamReportsPage() {
  return <Suspense><ExamReports /></Suspense>;
}
