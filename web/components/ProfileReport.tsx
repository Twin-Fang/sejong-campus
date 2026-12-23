"use client";

import { useState } from "react";
import { reportProfile, type ReportReason } from "@/lib/api";
import { attempt, REASONS } from "@/lib/community";
import { toast } from "@/lib/toast";
import { Button } from "./Button";
import { Sheet } from "./community/Sheet";
import s from "./profilePhoto.module.css";

/** 다른 학생의 공개 프로필을 신고한다. */
export function ProfileReport({ memberId }: { memberId: string }) {
  const [open, setOpen] = useState(false), [busy, setBusy] = useState(false);
  async function send(reason: ReportReason) {
    setBusy(true);
    const ok = await attempt(() => reportProfile(memberId, reason));
    setBusy(false);
    setOpen(false);
    if (ok) toast("신고했어요. 관리자가 확인할게요.");
  }
  return (
    <div className={s.report}>
      <Button variant="link" onClick={() => setOpen(true)}>프로필 신고하기</Button>
      {open ? (
        <Sheet title="왜 신고해요?" desc="누가 신고했는지는 다른 학생에게 알리지 않아요." onClose={() => setOpen(false)}>
          {REASONS.map((r) => <button key={r.value} type="button" disabled={busy} onClick={() => void send(r.value)}>{r.label}</button>)}
        </Sheet>
      ) : null}
    </div>
  );
}
