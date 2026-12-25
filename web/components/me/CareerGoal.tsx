"use client";

import { useState, type FormEvent } from "react";
import { Button } from "@/components/Button";
import f from "@/components/profile.module.css";
import { ApiError, saveProfile } from "@/lib/api";
import { useMe, useSetMe } from "@/lib/me";
import { toast, toastError } from "@/lib/toast";
import s from "./me.module.css";

/** 하고 싶은 일. 평점과 어학 점수처럼 그 자리에서 적고, 고치고, 지운다. */
export function CareerGoal() {
  const me = useMe(), setMe = useSetMe();
  const [goal, setGoal] = useState<string | null>(null); // null은 고치지 않는 때다
  const [busy, setBusy] = useState(false);

  async function save(careerGoal: string | null, done: string) {
    if (busy) return;
    setBusy(true);
    try {
      setMe(await saveProfile({ careerGoal }));
      toast(done);
      setGoal(null);
    } catch (err) {
      toastError(err instanceof ApiError ? err.message : "지금은 저장하지 못했어요. 잠시 뒤 다시 시도해 주세요.");
    }
    setBusy(false);
  }
  function submit(e: FormEvent) {
    e.preventDefault();
    if (goal?.trim()) void save(goal.trim(), "저장했어요");
    else toastError("하고 싶은 일을 적어 주세요.");
  }
  if (goal === null) return <>{me.careerGoal || "아직 적지 않았어요"} <Button variant="link" onClick={() => setGoal(me.careerGoal)}>{me.careerGoal ? "고치기" : "적기"}</Button></>;
  // .dl은 안의 div를 모두 두 칸으로 나눠서 section을 쓴다
  return (
    <section className={s.edit}>
      <h2>어떤 일을 하고 싶어요?</h2>
      <p>적어 두면 맞는 소식을 먼저 챙겨 드려요.</p>
      <form onSubmit={submit} noValidate>
        <input className={f.input} aria-label="하고 싶은 일" placeholder="예: 백엔드 개발자" maxLength={100} autoComplete="off" autoFocus data-has={goal.trim() ? "" : undefined} value={goal} onChange={(e) => setGoal(e.target.value)} />
        <p className={s.editActs}>
          <Button onClick={() => setGoal(null)}>닫기</Button>
          <Button variant="main" type="submit" className={f.save} data-off={goal.trim() ? undefined : ""}>저장하기</Button>
        </p>
        {me.careerGoal ? <Button variant="link" onClick={() => save(null, "적은 값을 지웠어요")}>적은 값 지우기</Button> : null}
      </form>
    </section>
  );
}
