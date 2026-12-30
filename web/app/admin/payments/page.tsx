"use client";

import { Button, Modal, Table } from "@mantine/core";
import { useState } from "react";
import { getAdminPayments, getProductSales, refundPaymentByAdmin, type AdminPayment, type CreditProduct } from "@/lib/api";
import { toast, toastError } from "@/lib/toast";
import { useAdmin } from "../adminMe";
import { AdminLink as Link } from "../AdminLink";
import { fullTime } from "../members/format";
import s from "../members/members.module.css";
import { PagedList } from "../members/PagedList";
import { useFail, useLoad } from "../useLoad";

const PRODUCT: Record<CreditProduct, string> = { SMALL: "작은 팩", MEDIUM: "중간 팩", LARGE: "큰 팩" };
const won = (n: number) => `${n.toLocaleString("ko-KR")}원`;

/** 결제 내역과 상품별 판매 비율. 환불하면 쓰지 않은 산 크레딧만큼 돌려준다. */
export default function PaymentsPage() {
  const fail = useFail(), { owner, can } = useAdmin();
  const { data: sales, reload: reloadSales } = useLoad(getProductSales);
  const [asking, setAsking] = useState<{ payment: AdminPayment; reload: () => void } | null>(null);
  const [busy, setBusy] = useState(false);
  const total = sales?.reduce((sum, it) => sum + it.count, 0) ?? 0;

  async function refund() {
    if (!asking) return;
    setBusy(true);
    try {
      await refundPaymentByAdmin(asking.payment.id);
      toast("환불했어요");
    } catch (err) {
      const message = fail(err, "지금은 환불하지 못했어요. 잠시 뒤 다시 시도해 주세요.");
      if (message) toastError(message);
    } finally {
      asking.reload();
      void reloadSales();
      setAsking(null);
      setBusy(false);
    }
  }
  return (
    <>
      {owner ? <p>상품과 가격, 결제 키는 <Link href="/admin/settings">설정</Link>의 크레딧 상품에서 바꿔요.</p> : null}
      {total ? (
        <Table className={s.table} verticalSpacing="sm" horizontalSpacing="lg" withTableBorder mb="lg">
          <Table.Thead><Table.Tr><Table.Th>상품</Table.Th><Table.Th>판매 비율</Table.Th><Table.Th>결제</Table.Th><Table.Th>환불</Table.Th></Table.Tr></Table.Thead>
          <Table.Tbody>{sales!.map((it) => <Table.Tr key={it.product}><Table.Td>{PRODUCT[it.product]}</Table.Td><Table.Td>{Math.round((it.count / total) * 100)}% ({it.count}건)</Table.Td><Table.Td>{won(it.amount)}</Table.Td><Table.Td>{won(it.refundAmount)}</Table.Td></Table.Tr>)}</Table.Tbody>
        </Table>
      ) : null}
      <PagedList load={getAdminPayments} unit="건" empty="학생이 충전하면 여기에 결제가 쌓여요">
        {(rows, reload) => (
          <div className={s.scroll}>
            <Table className={s.table} verticalSpacing="sm" horizontalSpacing="lg" withTableBorder>
              <Table.Thead><Table.Tr><Table.Th>결제한 때</Table.Th><Table.Th>학생</Table.Th><Table.Th>상품</Table.Th><Table.Th>금액</Table.Th><Table.Th>상태</Table.Th></Table.Tr></Table.Thead>
              <Table.Tbody>
                {rows.map((x) => (
                  <Table.Tr key={x.id}>
                    <Table.Td>{fullTime(x.paidAt)}</Table.Td>
                    <Table.Td>{x.memberId ? <Link href={`/admin/members/${x.memberId}`}>{x.name} · {x.studentId}</Link> : "탈퇴한 학생"}</Table.Td>
                    <Table.Td>{PRODUCT[x.product]} · {x.credit.toLocaleString("ko-KR")}크레딧</Table.Td>
                    <Table.Td>{won(x.amount)}</Table.Td>
                    <Table.Td>
                      {x.status === "PAID" ? can("PAYMENT_REFUND") ? <Button size="compact-md" variant="default" onClick={() => setAsking({ payment: x, reload })}>환불하기</Button> : "결제했어요"
                        : x.status === "REFUNDING" ? "환불을 확인하고 있어요"
                        : <>{won(x.refundAmount)} 환불{x.refundedAt ? <><br />{fullTime(x.refundedAt)} · {x.refundBy ?? "학생이 직접"}</> : null}</>}
                    </Table.Td>
                  </Table.Tr>
                ))}
              </Table.Tbody>
            </Table>
          </div>
        )}
      </PagedList>
      <Modal opened={!!asking} onClose={() => setAsking(null)} title="이 결제를 환불할까요?" centered closeButtonProps={{ "aria-label": "닫기" }}>
        <p>{asking ? `${asking.payment.name ?? "탈퇴한 학생"} · ${won(asking.payment.amount)}` : ""}</p>
        <p>학생에게 남은 산 크레딧만큼만 돌려줘요. 한 번만 환불할 수 있고 되돌릴 수 없어요.</p>
        <div className={s.confirm}>
          <Button variant="default" onClick={() => setAsking(null)}>닫기</Button>
          <Button loading={busy} onClick={() => void refund()}>환불하기</Button>
        </div>
      </Modal>
    </>
  );
}
