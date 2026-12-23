"use client";

import { useRouter } from "next/navigation";
import { useRef, useState, type FormEvent } from "react";
import { AuthPanel, authStyles as s } from "@/components/AuthShell";
import { Button } from "@/components/Button";
import { TextField } from "@/components/TextField";
import { ApiError, login } from "@/lib/api";
import { getReturnPath } from "@/lib/returnPath";
import { setSignupDraft } from "@/lib/signupDraft";
import { PRIVACY_URL, TERMS_URL } from "@/lib/sitePages";

export default function LoginPage() {
  const router = useRouter();
  const [studentId, setStudentId] = useState("");
  const [password, setPassword] = useState("");
  const [needHuman, setNeedHuman] = useState(false);
  const [human, setHuman] = useState(false);
  const [error, setError] = useState("");
  const [busy, setBusy] = useState(false);
  const passwordRef = useRef<HTMLInputElement>(null);

  async function submit(e: FormEvent) {
    e.preventDefault();
    if (busy) return;
    if (!/^\d{8}$/.test(studentId.trim())) return setError("학번 8자리를 확인해 주세요.");
    if (!password) return setError("포털 비밀번호를 입력해 주세요.");
    if (needHuman && !human) return setError("사람인지 먼저 확인해 주세요.");
    setBusy(true);
    try {
      const result = await login(studentId.trim(), password, human ? "ok" : undefined);
      if (result.status === "CONSENT_REQUIRED") {
        setSignupDraft({ ticket: result.ticket, items: result.items });
        router.push("/onboarding");
      } else router.push(getReturnPath());
    } catch (err) {
      setError(err instanceof ApiError ? err.message : "지금은 로그인하지 못했어요. 잠시 뒤 다시 시도해 주세요.");
      // 한 번 틀리면 다음 제출부터 사람 확인이 필요하다
      if (err instanceof ApiError && ["WRONG_CREDENTIALS", "CAPTCHA_REQUIRED", "CAPTCHA_FAILED"].includes(err.reason)) setNeedHuman(true);
      setHuman(false);
      setPassword("");
      passwordRef.current?.focus();
    } finally {
      setBusy(false);
    }
  }

  return (
    <AuthPanel screen="login">
      <form noValidate onSubmit={submit}>
        <h1>로그인</h1>
        <p className={s.sub}>세종대 포털 계정으로 로그인해요.</p>
        <TextField className={s.field} label="학번" name="studentId" inputMode="numeric" autoComplete="username" maxLength={8} placeholder="학번 8자리" value={studentId} onChange={(e) => setStudentId(e.target.value)} />
        <TextField className={s.field} label="포털 비밀번호" name="password" type="password" autoComplete="current-password" ref={passwordRef} value={password} onChange={(e) => setPassword(e.target.value)} />
        {needHuman ? (
          <label className={s.check}><input type="checkbox" checked={human} onChange={(e) => setHuman(e.target.checked)} /><span>사람이에요</span></label>
        ) : null}
        <p className={s.err} role="alert">{error}</p>
        <Button type="submit" variant="main" className={s.submit}>로그인하기</Button>
        <p className={`${s.sub} ${s.note}`}>비밀번호는 학생 확인에만 쓰고 저장하지 않아요.</p>
        <p className={`${s.sub} ${s.terms}`}>
          로그인하면 <a href={TERMS_URL} target="_blank" rel="noreferrer">이용약관</a>과 <a href={PRIVACY_URL} target="_blank" rel="noreferrer">개인정보처리방침</a>에 동의하게 돼요.
        </p>
      </form>
    </AuthPanel>
  );
}
