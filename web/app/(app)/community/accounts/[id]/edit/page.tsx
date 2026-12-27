"use client";

import { useRouter } from "next/navigation";
import { use, useState } from "react";
import { ImagePicker } from "@/app/(app)/clubs/ImagePicker";
import { BackLink } from "@/components/BackLink";
import { Button } from "@/components/Button";
import c from "@/components/community/community.module.css";
import { LeaveGuard } from "@/components/LeaveGuard";
import { OfficialGate } from "@/components/official/OfficialGate";
import { OfficialLogo } from "@/components/official/OfficialLogo";
import s from "@/components/official/official.module.css";
import { putOfficial, type OfficialProfile, type UploadedImage } from "@/lib/api";
import { attempt } from "@/lib/community";
import { useKept } from "@/lib/kept";
import { ACCOUNTS } from "@/lib/official";
import { toast } from "@/lib/toast";

function EditForm({ account }: { account: OfficialProfile }) {
  const router = useRouter(), [introduction, setIntroduction] = useKept("introduction", account.introduction), [logo, setLogo] = useState<UploadedImage | null>(null), [busy, setBusy] = useState(false);
  async function save(e: React.FormEvent) {
    e.preventDefault();
    setBusy(true);
    if (await attempt(() => putOfficial(account.id, { introduction: introduction.trim(), logoFileId: logo?.id ?? null }))) { toast("고쳤어요"); router.replace(`${ACCOUNTS}/${account.id}`); }
    else setBusy(false);
  }
  return (
    <div className={s.list}>
      <BackLink className={`${c.back} hit`} home={`${ACCOUNTS}/${account.id}`} />
      <LeaveGuard now={[introduction, logo]} from={[account.introduction, null]} />
      <h1>로고와 소개 고치기</h1>
      <p>이름을 바꾸려면 문의해 주세요.</p>
      <form className={s.form} onSubmit={save}>
        <OfficialLogo name={account.name} url={logo?.url ?? account.logoUrl} size={96} />
        <ImagePicker label="로고" purpose="CLUB_LOGO" image={null} onChange={setLogo} />
        <label>소개<textarea rows={4} maxLength={150} placeholder="어떤 일을 하는 단체인지 적어 보세요" value={introduction} onChange={(e) => setIntroduction(e.target.value)} /></label>
        <Button type="submit" variant="danger" disabled={busy}>저장하기</Button>
      </form>
    </div>
  );
}

/** 운영자가 로고와 소개를 고친다. 동아리는 동아리 화면에서 고친다 */
export default function EditAccountPage({ params }: { params: Promise<{ id: string }> }) {
  const { id } = use(params);
  return <OfficialGate id={id}>{(account) => <EditForm account={account} />}</OfficialGate>;
}
