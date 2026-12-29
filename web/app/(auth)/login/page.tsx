"use client";

import { useRouter } from "next/navigation";
import { useEffect, useRef, useState, type FormEvent } from "react";
import ai from "@/components/ai/ai.module.css";
import { AuthPanel, authStyles as s } from "@/components/AuthShell";
import { Button } from "@/components/Button";
import { Icon } from "@/components/Icon";
import { ShareBar } from "@/components/ShareBar";
import { TextField } from "@/components/TextField";
import { ApiError, login } from "@/lib/api";
import { AI_CONNECT, isFromAi } from "@/lib/aiConnect";
import { getReturnPath } from "@/lib/returnPath";
import { setSignupDraft } from "@/lib/signupDraft";
import { PRIVACY_URL, TERMS_URL } from "@/lib/sitePages";
import { toastError } from "@/lib/toast";

// 자판 위에 붙는 자동 완성 막대까지 비켜 둘 높이
const ABOVE_KEYBOARD = 64;

/** 아이폰 Safari는 자판과 그 위의 막대에 적는 칸이 반쯤 가려도 그대로 둔다. 자판이 올라오면 그만큼 아래에 여백을 두고 칸을 끌어올린다. */
function useAboveKeyboard() {
  const form = useRef<HTMLFormElement>(null);
  useEffect(() => {
    const view = window.visualViewport;
    if (!view) return;
    const lift = () => {
      const field = document.activeElement;
      if (!form.current) return;
      form.current.style.paddingBottom = `${Math.max(0, innerHeight - view.height)}px`;
      if (!form.current.contains(field)) return;
      const hidden = field!.getBoundingClientRect().bottom + ABOVE_KEYBOARD - view.offsetTop - view.height;
      if (hidden > 0) scrollBy({ top: hidden, behavior: "smooth" });
    };
    view.addEventListener("resize", lift);
    return () => view.removeEventListener("resize", lift);
  }, []);
  return form;
}

export default function LoginPage() {
  const router = useRouter();
  const [studentId, setStudentId] = useState("");
  const [password, setPassword] = useState("");
  const [needHuman, setNeedHuman] = useState(false);
  const [human, setHuman] = useState(false);
  const [busy, setBusy] = useState(false);
  const passwordRef = useRef<HTMLInputElement>(null), form = useAboveKeyboard();
  const back = getReturnPath(), next = back.startsWith(`${AI_CONNECT}?`) ? "로그인하면 AI 연결을 이어서 할 수 있어요" : isFromAi(back) ? "로그인하면 AI가 만든 초안을 바로 볼 수 있어요" : "";

  async function submit(e: FormEvent) {
    e.preventDefault();
    if (busy) return;
    if (!studentId.trim()) return toastError("학번이나 교번을 입력해 주세요.");
    if (!password) return toastError("포털 비밀번호를 입력해 주세요.");
    if (needHuman && !human) return toastError("사람인지 먼저 확인해 주세요.");
    setBusy(true);
    try {
      const result = await login(studentId.trim(), password, human ? "ok" : undefined);
      if (result.status === "CONSENT_REQUIRED") {
        setSignupDraft({ ticket: result.ticket, items: result.items });
        router.push("/onboarding");
      } else router.push(getReturnPath());
    } catch (err) {
      toastError(err instanceof ApiError ? err.message : "지금은 로그인하지 못했어요. 잠시 뒤 다시 시도해 주세요.");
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
      <form ref={form} noValidate onSubmit={submit}>
        {next ? <p className={ai.next}><Icon name="link" size={20} />{next}</p> : null}
        <h1>로그인</h1>
        <p className={s.sub}>세종대 포털 계정으로 로그인해요.</p>
        <TextField className={s.field} label="학번 또는 교번" name="studentId" autoComplete="username" autoCapitalize="none" value={studentId} onChange={(e) => setStudentId(e.target.value)} />
        <TextField className={s.field} label="포털 비밀번호" name="password" type="password" autoComplete="current-password" ref={passwordRef} value={password} onChange={(e) => setPassword(e.target.value)} />
        {needHuman ? (
          <label className={s.check}><input type="checkbox" checked={human} onChange={(e) => setHuman(e.target.checked)} /><span>사람이에요</span></label>
        ) : null}
        <Button type="submit" variant="main" className={s.submit}>로그인하기</Button>
        <p className={`${s.sub} ${s.terms}`}>
          로그인하면 <a href={TERMS_URL} target="_blank" rel="noreferrer">이용약관</a>과 <a href={PRIVACY_URL} target="_blank" rel="noreferrer">개인정보처리방침</a>에 동의하게 돼요.
        </p>
        <ShareBar />
      </form>
    </AuthPanel>
  );
}
