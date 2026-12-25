"use client";

import { useRouter, useSearchParams } from "next/navigation";
import { Suspense, useEffect, useState } from "react";
import { BackLink } from "@/components/BackLink";
import { Button } from "@/components/Button";
import c from "@/components/community/community.module.css";
import { LeaveGuard } from "@/components/LeaveGuard";
import m from "@/components/market/market.module.css";
import { TextField } from "@/components/TextField";
import ui from "@/components/ui.module.css";
import { applyClubManager, getClubs, type ClubSummary } from "@/lib/api";
import { attempt } from "@/lib/community";
import { useKept } from "@/lib/kept";
import { toast } from "@/lib/toast";

function Apply() {
  const router = useRouter(), asked = useSearchParams().get("club");
  const [clubs, setClubs] = useState<ClubSummary[]>([]), [clubId, setClubId] = useKept("clubId", asked ?? "");
  const [role, setRole] = useKept("role", ""), [evidence, setEvidence] = useKept("evidence", ""), [sending, setSending] = useState(false);
  useEffect(() => { void attempt(async () => setClubs(await getClubs())); }, []);
  const ready = !!clubId && !!role.trim() && !!evidence.trim() && !sending;
  async function send(e: React.FormEvent) {
    e.preventDefault();
    if (!ready) return;
    setSending(true);
    if (await attempt(() => applyClubManager({ clubId, role: role.trim(), evidence: evidence.trim() }))) {
      toast("신청했어요. 확인할게요.");
      router.replace("/clubs/mine");
    } else setSending(false);
  }
  return (
    <form className={`${c.form} ${m.form}`} onSubmit={send}>
      <LeaveGuard now={[role, evidence]} from={["", ""]} />
      <BackLink className={`${c.back} hit`} />
      <h1>운영진으로 신청하기</h1>
      <p className={m.tip}>확인이 끝나면 동아리 소개를 고치고 모집 글과 소식을 올릴 수 있어요.</p>
      <label className={ui.field}>동아리<select value={clubs.length ? clubId : ""} onChange={(e) => setClubId(e.target.value)}><option value="" disabled>동아리를 골라 주세요</option>{clubs.map((it) => <option key={it.id} value={it.id}>{it.name}</option>)}</select></label>
      <TextField label="맡은 일" placeholder="회장" maxLength={20} value={role} onChange={(e) => setRole(e.target.value)} />
      <label className={m.area}>운영진인지 확인할 수 있는 내용<textarea maxLength={500} rows={4} placeholder="동아리 공식 채널 주소처럼 확인할 수 있는 내용을 적어 주세요" value={evidence} onChange={(e) => setEvidence(e.target.value)} /></label>
      <div className={c.dock}><Button type="submit" variant="main" disabled={!ready}>{sending ? "보내고 있어요" : "신청하기"}</Button></div>
    </form>
  );
}

export default function ClubApplyPage() {
  return <Suspense><Apply /></Suspense>;
}
