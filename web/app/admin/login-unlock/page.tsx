"use client";

import { Button, Modal, TextInput } from "@mantine/core";
import { useState, type FormEvent } from "react";
import { unlockLogin } from "@/lib/api";
import { toastError } from "@/lib/toast";
import credits from "../credits/credits.module.css";
import members from "../members/members.module.css";
import { useFail } from "../useLoad";

export default function LoginUnlockPage() {
  const fail = useFail();
  const [studentId, setStudentId] = useState("");
  const [invalid, setInvalid] = useState(false);
  const [result, setResult] = useState("");
  const [open, setOpen] = useState(false);
  const [busy, setBusy] = useState(false);
  const id = studentId.trim();

  function ask(e: FormEvent) {
    e.preventDefault();
    const valid = /^\d{8}$/.test(id);
    setInvalid(!valid);
    setResult(valid ? "" : "학번 8자리를 확인해 주세요.");
    setOpen(valid);
  }
  async function unlock() {
    setBusy(true);
    try {
      const { unlocked } = await unlockLogin(id);
      setResult(unlocked ? `${id} 학번의 오늘 틀린 기록을 지웠어요. 이제 다시 로그인할 수 있어요.` : `${id} 학번은 오늘 틀린 기록이 없어요. 학번을 다시 확인해 주세요.`);
      setOpen(false);
    } catch (err) {
      const message = fail(err, "지금은 처리하지 못했어요. 잠시 뒤 다시 시도해 주세요.");
      if (message) toastError(message);
    } finally {
      setBusy(false);
    }
  }
  return (
    <>
      <p className={credits.lead}>하루에 3번 틀려 막힌 학생이 오늘 다시 로그인할 수 있게 해요. 풀기 전에 학교 포털에서 비밀번호가 맞는지 먼저 확인하도록 안내해 주세요. 계속 틀리면 포털 계정이 잠길 수 있어요.</p>
      <form className={credits.find} noValidate onSubmit={ask}>
        <TextInput label="학번" placeholder="학번 8자리" inputMode="numeric" autoComplete="off" maxLength={8} value={studentId} error={invalid} onChange={(e) => setStudentId(e.currentTarget.value)} />
        <Button type="submit">제한 풀기</Button>
      </form>
      <p role="status">{result}</p>
      <Modal opened={open} onClose={() => setOpen(false)} title={`${id} 학번의 로그인 제한을 풀까요?`} centered closeButtonProps={{ "aria-label": "닫기" }}>
        <div className={members.form}>
          <span>학생이 학교 포털에서 비밀번호를 확인했는지 먼저 물어봐 주세요. 풀면 오늘 3번 더 시도할 수 있어요.</span>
          <div className={members.confirm}>
            <Button variant="default" onClick={() => setOpen(false)}>닫기</Button>
            <Button loading={busy} onClick={() => void unlock()}>제한 풀기</Button>
          </div>
        </div>
      </Modal>
    </>
  );
}
