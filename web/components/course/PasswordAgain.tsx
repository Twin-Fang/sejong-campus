"use client";

import { useState, type FormEvent } from "react";
import { Button } from "@/components/Button";
import { TextField } from "@/components/TextField";
import { connectEcampus, connectSchool, type EcampusConnection } from "@/lib/api";
import { attempt } from "@/lib/community";
import { toastError } from "@/lib/toast";
import s from "./course.module.css";

/** 저장한 학교 비밀번호가 없거나 학교가 거절했을 때 다시 받아 집현캠퍼스를 잇는다 */
export function PasswordAgain({ rejected = false, onConnected }: { /** 학교가 전에 쓰던 비밀번호를 거절했다 */ rejected?: boolean; onConnected: (connection: EcampusConnection) => void }) {
  const [password, setPassword] = useState(""), [busy, setBusy] = useState(false);
  async function submit(e: FormEvent) {
    e.preventDefault();
    if (busy) return;
    if (!password) return toastError("포털 비밀번호를 입력해 주세요.");
    setBusy(true);
    if (!await attempt(async () => { await connectSchool(password); onConnected(await connectEcampus()); })) { setPassword(""); setBusy(false); }
  }
  return (
    <form className={s.password} noValidate onSubmit={(e) => void submit(e)}>
      <h2>학교 비밀번호를 다시 알려 주세요</h2>
      <p>{rejected ? "학교가 전에 쓰던 비밀번호를 받지 않았어요. 새 비밀번호를 넣으면 과목 소식을 다시 받아요." : "비밀번호를 넣으면 이어서 연결해요."}</p>
      <TextField label="포털 비밀번호" name="password" type="password" autoComplete="current-password" value={password} onChange={(e) => setPassword(e.target.value)} />
      <Button type="submit" variant="main" disabled={busy}>{busy ? "연결하고 있어요" : "다시 연결하기"}</Button>
    </form>
  );
}
