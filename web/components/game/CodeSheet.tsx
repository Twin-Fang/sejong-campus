"use client";

import { useState, type FormEvent } from "react";
import { Button } from "@/components/Button";
import { Sheet } from "@/components/community/Sheet";
import { TextField } from "@/components/TextField";
import { attempt } from "@/lib/community";
import s from "./game.module.css";

const CODE_LENGTH = 4;

/** 방 코드를 적고 들어간다. 미니게임과 퀴즈가 같이 쓴다 */
export function CodeSheet({ title, desc, enter, onClose }: { title: string; desc: string; enter: (code: string) => Promise<unknown>; onClose: () => void }) {
  const [code, setCode] = useState(""), [busy, setBusy] = useState(false), ready = code.trim().length === CODE_LENGTH && !busy;
  async function submit(e?: FormEvent) {
    e?.preventDefault();
    if (!ready) return;
    setBusy(true);
    await attempt(() => enter(code.trim()));
    setBusy(false);
  }
  return (
    <Sheet title={title} desc={desc} onClose={onClose}
      form={<form onSubmit={(e) => void submit(e)}><TextField label="네 글자 코드" autoFocus maxLength={CODE_LENGTH} autoCapitalize="characters" autoComplete="off" placeholder="예: MN4K" value={code} onChange={(e) => setCode(e.target.value)} /></form>}
      action={<Button variant="danger" className={s.done} disabled={!ready} onClick={() => void submit()}>들어가기</Button>} />
  );
}
