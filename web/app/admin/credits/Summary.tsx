"use client";

import { Button, Modal, NumberInput, TextInput } from "@mantine/core";
import { useState, type FormEvent } from "react";
import { getCreditSummary, grantCreditToAll } from "@/lib/api";
import { toast, toastError } from "@/lib/toast";
import { useAdmin } from "../adminMe";
import { useFail, useLoad } from "../useLoad";
import s from "./credits.module.css";
import { number } from "./HistoryTable";

/** 크레딧 현황과 모든 회원에게 지급하기. 되돌릴 수 없어 받을 회원 수를 보여 주고 한 번 더 묻는다. */
export function Summary({ onGranted }: { onGranted: () => void }) {
  const fail = useFail(), { can } = useAdmin();
  const { data, error, reload } = useLoad(getCreditSummary);
  const [open, setOpen] = useState(false);
  const [amount, setAmount] = useState<number | string>("");
  const [reason, setReason] = useState("");
  const [busy, setBusy] = useState(false);

  async function grant(e: FormEvent) {
    e.preventDefault();
    setBusy(true);
    try {
      await grantCreditToAll(Number(amount), reason.trim());
      setOpen(false);
      setAmount("");
      setReason("");
      toast("모든 회원에게 지급했어요");
      void reload();
      onGranted();
    } catch (err) {
      const message = fail(err, "지금은 지급하지 못했어요. 잠시 뒤 다시 시도해 주세요.");
      if (message) toastError(message);
    } finally {
      setBusy(false);
    }
  }
  if (error) return <p role="alert">{error}</p>;
  if (!data) return <p role="status">불러오고 있어요</p>;
  const rows = [["학생들이 가진 크레딧", number(data.balance)], ["오늘 지급", number(data.todayGiven)], ["오늘 쓰거나 회수", number(data.todayUsed)], ["오늘 AI 답변", `${number(data.todayAnswers)} / ${number(data.dailyAnswers)}`]];
  return (
    <div className={s.summary}>
      <dl>{rows.map(([label, value]) => <div key={label}><dt>{label}</dt><dd>{value}</dd></div>)}</dl>
      {can("CREDIT_ADJUST") ? <Button variant="default" onClick={() => setOpen(true)}>모든 회원에게 지급</Button> : null}
      <Modal opened={open} onClose={() => setOpen(false)} title={`회원 ${number(data.memberCount)}명에게 지급할까요?`} centered closeButtonProps={{ "aria-label": "닫기" }}>
        <form className={s.grant} onSubmit={(e) => void grant(e)}>
          <p>한 번 지급하면 한꺼번에 회수할 수 없어요.</p>
          <NumberInput label="한 명이 받을 크레딧" value={amount} onChange={setAmount} min={1} max={100_000} allowDecimal={false} allowNegative={false} required />
          <TextInput label="사유 (학생에게도 보여요)" value={reason} onChange={(e) => setReason(e.currentTarget.value)} maxLength={100} required />
          <div>
            <Button variant="default" onClick={() => setOpen(false)}>닫기</Button>
            <Button type="submit" loading={busy} disabled={!Number(amount) || !reason.trim()}>{Number(amount) ? `${number(Number(amount))}크레딧씩 지급하기` : "지급하기"}</Button>
          </div>
        </form>
      </Modal>
    </div>
  );
}
