"use client";

import Link from "next/link";
import { useRouter } from "next/navigation";
import { useEffect, useRef, useState, type FormEvent } from "react";
import { AuthPanel, authStyles as s } from "@/components/AuthShell";
import { Button } from "@/components/Button";
import { TextField } from "@/components/TextField";
import { adminLogin, ApiError, getAdminMe } from "@/lib/api";

export default function AdminLoginPage() {
  const router = useRouter();
  const [username, setUsername] = useState("");
  const [password, setPassword] = useState("");
  const [error, setError] = useState("");
  const [busy, setBusy] = useState(false);
  const passwordRef = useRef<HTMLInputElement>(null);

  // 로그인한 채로 오면 관리자 화면으로 보낸다. 확인에 실패하면 로그인 화면에 그대로 둔다
  useEffect(() => {
    getAdminMe().then(() => router.replace("/admin"), () => {});
  }, [router]);

  async function submit(e: FormEvent) {
    e.preventDefault();
    if (busy) return;
    if (!username.trim() || !password) return setError("아이디와 비밀번호를 적어 주세요.");
    setBusy(true);
    try {
      await adminLogin(username.trim(), password);
      router.replace("/admin/settings");
    } catch (err) {
      setError(err instanceof ApiError ? err.message : "지금은 로그인하지 못했어요. 잠시 뒤 다시 시도해 주세요.");
      setPassword("");
      passwordRef.current?.focus();
      setBusy(false);
    }
  }

  return (
    <AuthPanel screen="login">
      <form noValidate onSubmit={submit}>
        <h1>관리자 로그인</h1>
        <p className={s.sub}>받은 관리자 계정으로 로그인해요.</p>
        <TextField className={s.field} label="아이디" name="username" autoComplete="username" autoCapitalize="none" value={username} onChange={(e) => setUsername(e.target.value)} />
        <TextField className={s.field} label="비밀번호" name="password" type="password" autoComplete="current-password" ref={passwordRef} value={password} onChange={(e) => setPassword(e.target.value)} />
        <p className={s.err} role="alert">{error}</p>
        <Button type="submit" variant="main" className={s.submit} disabled={busy}>{busy ? "로그인하고 있어요" : "로그인하기"}</Button>
        {/* 학생 로그인과 줄 수가 같아야 두 화면을 오갈 때 입력 칸이 움직이지 않는다 */}
        <p className={`${s.sub} ${s.note}`}>관리자만 들어올 수 있어요.</p>
        <p className={`${s.sub} ${s.note}`}><Link href="/login" style={{ color: "inherit" }}>학생 로그인으로 가기</Link></p>
      </form>
    </AuthPanel>
  );
}
