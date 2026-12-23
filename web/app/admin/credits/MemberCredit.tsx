"use client";

import { Button, NumberInput, Pagination, SegmentedControl, Table, TextInput } from "@mantine/core";
import { useEffect, useState, type FormEvent } from "react";
import { adjustCredit, getMemberCredit, type Credit, type CreditMember } from "@/lib/api";
import { toast } from "@/lib/toast";
import { formatTime } from "../settings/formatTime";
import { useFail } from "../useLoad";
import s from "./credits.module.css";

const number = (n: number) => n.toLocaleString("ko-KR");

/** 회원 한 명의 잔액과 내역. 지급하거나 회수하면 첫 쪽으로 돌아간다. */
export function MemberCredit({ member }: { member: CreditMember }) {
  const fail = useFail();
  const [credit, setCredit] = useState<Credit | null>(null);
  const [error, setError] = useState("");
  const [page, setPage] = useState(0);
  const [kind, setKind] = useState("give");
  const [amount, setAmount] = useState<number | string>("");
  const [reason, setReason] = useState("");
  const [busy, setBusy] = useState(false);

  useEffect(() => {
    let stale = false;
    getMemberCredit(member.id, page).then((next) => { if (!stale) setCredit(next); }, (err) => { if (!stale) setError(fail(err)); });
    return () => { stale = true; };
  }, [member.id, page, fail]);

  async function submit(e: FormEvent) {
    e.preventDefault();
    setBusy(true);
    try {
      setCredit(await adjustCredit(member.id, kind === "give" ? Number(amount) : -Number(amount), reason.trim()));
      setPage(0);
      setAmount("");
      setReason("");
      toast(kind === "give" ? "크레딧을 지급했어요" : "크레딧을 회수했어요");
    } catch (err) {
      const message = fail(err, "지금은 처리하지 못했어요. 잠시 뒤 다시 시도해 주세요.");
      if (message) toast(message);
    } finally {
      setBusy(false);
    }
  }
  if (error) return <p role="alert">{error}</p>;
  if (!credit) return <p role="status">불러오고 있어요</p>;
  return (
    <section className={s.member} aria-labelledby="credit-member">
      <h2 id="credit-member">{member.name}{member.major ? ` · ${member.major}` : ""}</h2>
      <p className={s.balance}><strong>{number(credit.balance)}</strong> 크레딧<small>받은 크레딧 {number(credit.earned)} · 산 크레딧 {number(credit.paid)}</small></p>
      <form className={s.adjust} onSubmit={(e) => void submit(e)}>
        <SegmentedControl aria-label="지급하거나 회수하기" value={kind} onChange={setKind} data={[{ value: "give", label: "지급" }, { value: "take", label: "회수" }]} />
        <NumberInput label="크레딧" value={amount} onChange={setAmount} min={1} max={100_000} allowDecimal={false} allowNegative={false} required />
        <TextInput className={s.reason} label="사유 (학생에게도 보여요)" value={reason} onChange={(e) => setReason(e.currentTarget.value)} maxLength={100} required />
        <Button type="submit" loading={busy} disabled={!Number(amount) || !reason.trim()}>{kind === "give" ? "지급하기" : "회수하기"}</Button>
      </form>
      {credit.histories.content.length ? (
        <Table.ScrollContainer minWidth={640}>
          <Table className={s.table} verticalSpacing="sm" horizontalSpacing="lg" withTableBorder>
            <Table.Thead><Table.Tr><Table.Th>일시</Table.Th><Table.Th>내용</Table.Th><Table.Th>변동</Table.Th><Table.Th>남은 크레딧</Table.Th><Table.Th>처리한 사람</Table.Th></Table.Tr></Table.Thead>
            <Table.Tbody>
              {credit.histories.content.map((it) => (
                <Table.Tr key={it.id}>
                  <Table.Td>{formatTime(it.createdAt)}</Table.Td>
                  <Table.Td>{it.label}{it.reason ? <small>{it.reason}</small> : null}</Table.Td>
                  <Table.Td>{it.amount > 0 ? "+" : ""}{number(it.amount)}</Table.Td>
                  <Table.Td>{number(it.balance)}</Table.Td>
                  <Table.Td>{it.handledBy ?? "자동"}</Table.Td>
                </Table.Tr>
              ))}
            </Table.Tbody>
          </Table>
        </Table.ScrollContainer>
      ) : <p>크레딧을 받거나 쓰면 여기에 내역이 쌓여요.</p>}
      {credit.histories.page.totalPages > 1 ? <Pagination total={credit.histories.page.totalPages} value={page + 1} onChange={(next) => setPage(next - 1)} /> : null}
    </section>
  );
}
