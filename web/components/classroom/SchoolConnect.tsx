"use client";

import { useState, type FormEvent, type ReactNode } from "react";
import a from "@/app/(app)/account.module.css";
import { Button } from "@/components/Button";
import { TextField } from "@/components/TextField";
import { ApiError, connectSchool } from "@/lib/api";
import { toastError } from "@/lib/toast";
import s from "./classroom.module.css";

/** 학교 접속이 끊겼을 때 비밀번호를 다시 받는 화면. 저장한 비밀번호가 없거나 학교가 거절했을 때 나온다. inline이면 이미 제목이 있는 화면 안에 넣는다. head는 제목 위에 남길 뒤로 가기와 탭이다. */
export function SchoolConnect({ onConnected, inline = false, head }: { onConnected: () => void; inline?: boolean; head?: ReactNode }) {
  const [password, setPassword] = useState(""), [busy, setBusy] = useState(false);
  async function submit(e: FormEvent) {
    e.preventDefault();
    if (busy) return;
    if (!password) return toastError("포털 비밀번호를 입력해 주세요.");
    setBusy(true);
    try {
      await connectSchool(password);
      onConnected();
    } catch (err) {
      toastError(err instanceof ApiError ? err.message : "학교 포털에 연결하지 못했어요. 잠시 뒤 다시 시도해 주세요.");
      setPassword("");
      setBusy(false);
    }
  }
  return (
    <div className={inline ? undefined : a.page}>
      {head}
      {inline ? null : <h1>학교 계정을 한 번 더 확인할게요</h1>}
      <p className={a.sub}>학교와 연결이 끊겼어요. 비밀번호를 넣으면 이어서 할 수 있어요.</p>
      <form className={s.form} noValidate onSubmit={submit}>
        <TextField label="포털 비밀번호" name="password" type="password" autoComplete="current-password" value={password} onChange={(e) => setPassword(e.target.value)} />
        <p className={s.hint}>비밀번호는 암호화해서 보관하고, 학교에서 내 정보를 받을 때만 써요.</p>
        <Button type="submit" variant="main" disabled={busy}>{busy ? "연결하고 있어요" : "연결하고 계속하기"}</Button>
      </form>
    </div>
  );
}
