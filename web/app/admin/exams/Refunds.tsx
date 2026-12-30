"use client";

import { Button, Modal, SegmentedControl, Table } from "@mantine/core";
import { useCallback, useState } from "react";
import { decideExamRefund, getExamRefunds, type ExamRefund } from "@/lib/api";
import { toast, toastError } from "@/lib/toast";
import { refreshPending } from "../AdminNav";
import { fullTime } from "../members/format";
import s from "../members/members.module.css";
import { PagedList } from "../members/PagedList";
import { ReporterLink } from "../reports/ReporterLink";
import { useFail } from "../useLoad";
import { Material, Seller } from "./Material";

const number = (n: number) => n.toLocaleString("ko-KR");

/** 산 학생이 낸 환불 요청. 승인하면 그 학생에게만 환불하고 자료는 그대로 판다. */
export function Refunds() {
  const fail = useFail();
  const [handled, setHandled] = useState(false);
  const [busy, setBusy] = useState(false);
  const [asking, setAsking] = useState<{ refund: ExamRefund; approved: boolean; reload: () => void } | null>(null);
  const load = useCallback((page: number) => getExamRefunds(handled, page), [handled]);

  async function decide({ refund, approved, reload }: NonNullable<typeof asking>) {
    setBusy(true);
    try {
      await decideExamRefund(refund.request.id, approved);
      toast(approved ? "환불했어요" : "환불하지 않기로 했어요");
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
  return (
    <>
      <div className={s.chips}><SegmentedControl aria-label="처리 상태" value={String(handled)} onChange={(next) => setHandled(next === "true")} data={[{ value: "false", label: "확인할 것" }, { value: "true", label: "처리한 것" }]} /></div>
      <PagedList key={String(handled)} load={load} unit="건" empty={handled ? "처리한 요청이 여기에 모여요" : "환불 요청을 모두 확인했어요"}>
        {(rows, reload) => (
          <div className={s.scroll}>
            <Table className={s.table} verticalSpacing="sm" horizontalSpacing="lg" withTableBorder>
              <Table.Thead><Table.Tr><Table.Th>요청한 이유</Table.Th><Table.Th>구매</Table.Th><Table.Th>자료</Table.Th><Table.Th>처리</Table.Th></Table.Tr></Table.Thead>
              <Table.Tbody>
                {rows.map((refund) => {
                  const { request: r, reason, material } = refund;
                  return (
                    <Table.Tr key={r.id}>
                      <Table.Td className={s.text}><strong>{reason}</strong>{r.detail ? <><br />{r.detail}</> : null}<br />{fullTime(r.createdAt)}에 요청했어요</Table.Td>
                      <Table.Td className={s.text}><ReporterLink reporter={r.buyer} /><br />{fullTime(r.purchasedAt)}에 샀어요<br />{number(r.price)}크레딧 · 판매자 적립 {number(r.sellerAmount)}</Table.Td>
                      <Table.Td className={s.text}><Material of={material} /><Seller of={material} />{material.removedAt ? <><br />삭제를 확정한 자료예요</> : null}</Table.Td>
                      <Table.Td>
                        {r.handledAt ? <>{r.approved ? "환불했어요" : "환불하지 않았어요"}<br />{r.handledBy} · {fullTime(r.handledAt)}</> : <>
                          <Button size="compact-md" mr={8} variant="default" disabled={busy} onClick={() => setAsking({ refund, approved: false, reload })}>거절</Button>
                          <Button size="compact-md" disabled={busy} onClick={() => setAsking({ refund, approved: true, reload })}>승인</Button>
                        </>}
                      </Table.Td>
                    </Table.Tr>
                  );
                })}
              </Table.Tbody>
            </Table>
          </div>
        )}
      </PagedList>
      <Modal opened={!!asking} onClose={() => setAsking(null)} title={asking?.approved ? "이 학생에게 환불할까요?" : "환불 요청을 거절할까요?"} centered closeButtonProps={{ "aria-label": "닫기" }}>
        <p>{asking?.approved ? "낸 크레딧을 돌려주고 판매자의 적립과 이 학생의 좋아요 보상을 회수해요. 모자란 만큼은 다음 판매 크레딧에서 빼요. 자료는 그대로 팔아요." : "거절하면 이 학생은 같은 구매로 다시 요청할 수 없어요."} 처리하면 되돌릴 수 없어요.</p>
        <div className={s.confirm}>
          <Button variant="default" onClick={() => setAsking(null)}>닫기</Button>
          <Button loading={busy} onClick={() => { if (asking) void decide(asking); }}>{asking?.approved ? "환불하기" : "거절하기"}</Button>
        </div>
      </Modal>
    </>
  );
}
