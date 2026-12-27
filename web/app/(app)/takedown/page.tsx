"use client";

import { useEffect, useState, type FormEvent } from "react";
import { BackLink } from "@/components/BackLink";
import { Button } from "@/components/Button";
import e from "@/components/exam/exam.module.css";
import { LeaveGuard } from "@/components/LeaveGuard";
import s from "@/components/review/review.module.css";
import { TextField } from "@/components/TextField";
import { ApiError, findTakedownTargets, requestTakedown, type TakedownTarget } from "@/lib/api";
import { kindLabel } from "@/lib/exam";
import { toastError } from "@/lib/toast";

const TYPING_MS = 300;

/** 저작권 삭제 요청. 학교 계정이 없는 저작권자도 쓰도록 로그인하지 않아도 열린다. */
export default function TakedownPage() {
  const [query, setQuery] = useState("");
  const [found, setFound] = useState<TakedownTarget[] | null>(null);
  const [picked, setPicked] = useState<TakedownTarget | null>(null);
  const [name, setName] = useState("");
  const [email, setEmail] = useState("");
  const [reason, setReason] = useState("");
  const [busy, setBusy] = useState(false);
  const [done, setDone] = useState(false);
  useEffect(() => {
    if (query.trim().length < 2) return;
    let alive = true;
    const timer = setTimeout(() => {
      findTakedownTargets(query).then((rows) => { if (alive) setFound(rows); }, (err) => { if (alive) toastError(err instanceof ApiError ? err.message : "지금은 찾지 못했어요. 잠시 뒤 다시 시도해 주세요."); });
    }, TYPING_MS);
    return () => { alive = false; clearTimeout(timer); };
  }, [query]);

  async function submit(ev: FormEvent) {
    ev.preventDefault();
    if (!picked) return;
    setBusy(true);
    try {
      await requestTakedown({ materialId: picked.id, name: name.trim(), email: email.trim(), reason: reason.trim() });
      setDone(true);
    } catch (err) {
      toastError(err instanceof ApiError ? err.message : "지금은 보내지 못했어요. 잠시 뒤 다시 시도해 주세요.");
    } finally {
      setBusy(false);
    }
  }
  if (done) {
    return (
      <div className={s.page}>
        <h1>요청을 받았어요</h1>
        <p className={s.about}>자료를 바로 숨겼어요. 산 학생도 더는 받을 수 없어요. 확인한 뒤 적어 주신 이메일로 결과를 알려 드려요.</p>
      </div>
    );
  }
  return (
    <div className={s.page}>
      <BackLink className={`${s.back} hit`} />
      <LeaveGuard now={[name, email, reason]} from={["", "", ""]} />
      <h1>저작권 삭제 요청</h1>
      <p className={s.about}>내 시험 문제나 강의 자료가 족보에 올라왔다면 알려 주세요. 요청을 받으면 바로 숨겨요.</p>
      {!picked ? <>
        <TextField label="자료 찾기" type="search" placeholder="과목이나 교수 이름 두 글자 이상" value={query} onChange={(ev) => setQuery(ev.target.value)} />
        <p className={s.count} role="status">{query.trim().length < 2 || !found ? "" : found.length ? `자료 ${found.length}개` : "맞는 자료를 찾지 못했어요."}</p>
        <ul className={s.list}>
          {query.trim().length < 2 ? null : found?.map((it) => <li key={it.id}><button type="button" className={s.course} onClick={() => setPicked(it)}><span><b>{it.courseName}</b><small>{it.instructor} 교수님 · {it.termName}</small></span><small>{kindLabel(it.kind)}</small></button></li>)}
        </ul>
      </> : (
        <form className={s.form} onSubmit={(ev) => void submit(ev)}>
          <p className={s.content}><b>{picked.courseName}</b> · {picked.instructor} 교수님 · {picked.termName}</p>
          <TextField label="이름" autoComplete="name" required maxLength={50} value={name} onChange={(ev) => setName(ev.target.value)} />
          <TextField label="이메일" type="email" autoComplete="email" required maxLength={100} value={email} onChange={(ev) => setEmail(ev.target.value)} />
          <label className={s.text}>어떤 권리가 있는 자료예요?<textarea rows={4} required maxLength={500} value={reason} onChange={(ev) => setReason(ev.target.value)} /></label>
          <p className={e.notice}>이름과 이메일, 접속한 주소는 요청을 확인하고 답을 드리는 데만 써요.</p>
          <Button variant="main" type="submit" disabled={busy || !name.trim() || !email.trim() || !reason.trim()}>삭제 요청하기</Button>
          <Button variant="link" onClick={() => setPicked(null)}>다른 자료 고르기</Button>
        </form>
      )}
    </div>
  );
}
