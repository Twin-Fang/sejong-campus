"use client";

import { useRouter } from "next/navigation";
import { use, useState } from "react";
import { BackLink } from "@/components/BackLink";
import { Button } from "@/components/Button";
import c from "@/components/community/community.module.css";
import { LeaveGuard } from "@/components/LeaveGuard";
import m from "@/components/market/market.module.css";
import { TextField } from "@/components/TextField";
import { putClubIntroduction, type Club } from "@/lib/api";
import { attempt } from "@/lib/community";
import { useKept } from "@/lib/kept";
import { toast } from "@/lib/toast";
import { ImagePicker } from "../../../ImagePicker";
import { ManagedClub } from "../ManagedClub";

function IntroductionForm({ club }: { club: Club }) {
  const router = useRouter();
  const [summary, setSummary] = useKept("summary", club.summary ?? ""), [description, setDescription] = useKept("description", club.description ?? "");
  const [meeting, setMeeting] = useKept("meeting", club.meeting ?? ""), [fee, setFee] = useKept("fee", club.fee ?? ""), [channelUrl, setChannelUrl] = useKept("channelUrl", club.channelUrl ?? "");
  const [logo, setLogo] = useKept("logo", club.logo), [sending, setSending] = useState(false);
  const link = channelUrl.trim(), badUrl = !!link && !link.startsWith("https://"), ready = !!summary.trim() && !badUrl && !sending;
  async function send(e: React.FormEvent) {
    e.preventDefault();
    if (!ready) return;
    setSending(true);
    const body = { summary: summary.trim(), description: description.trim() || null, meeting: meeting.trim() || null, fee: fee.trim() || null, channelUrl: link || null, logoFileId: logo?.id ?? null };
    if (await attempt(() => putClubIntroduction(club.id, body))) {
      toast("소개를 저장했어요");
      router.replace(`/clubs/${club.id}/manage/posts`);
    } else setSending(false);
  }
  return (
    <form className={`${c.form} ${m.form}`} onSubmit={send}>
      <LeaveGuard now={[summary, description, meeting, fee, channelUrl, logo]}
        from={[club.summary ?? "", club.description ?? "", club.meeting ?? "", club.fee ?? "", club.channelUrl ?? "", club.logo]} />
      <BackLink className={`${c.back} hit`} />
      <h1>{club.name} 소개 고치기</h1>
      <h2>로고</h2>
      <ImagePicker label="로고" purpose="CLUB_LOGO" image={logo} onChange={setLogo} />
      <TextField label="한 줄 소개" maxLength={60} value={summary} onChange={(e) => setSummary(e.target.value)} />
      <label className={m.area}>자세한 소개<textarea maxLength={2000} rows={6} value={description} onChange={(e) => setDescription(e.target.value)} /></label>
      <TextField label="모임" placeholder="매주 수요일 저녁 7시" maxLength={60} value={meeting} onChange={(e) => setMeeting(e.target.value)} />
      <TextField label="회비" placeholder="한 학기 2만 원" maxLength={60} value={fee} onChange={(e) => setFee(e.target.value)} />
      <TextField label="공식 채널 주소" type="url" placeholder="https://" maxLength={500} value={channelUrl} onChange={(e) => setChannelUrl(e.target.value)} />
      {badUrl ? <p className={m.error} role="alert">https://로 시작하는 주소를 적어 주세요.</p> : <p className={m.tip}>개인 전화번호 대신 동아리 공식 채널을 적어 주세요. 소개는 누구나 볼 수 있어요.</p>}
      <div className={c.dock}><Button type="submit" variant="main" disabled={!ready}>{sending ? "저장하고 있어요" : "소개 저장하기"}</Button></div>
    </form>
  );
}

export default function IntroductionPage({ params }: { params: Promise<{ id: string }> }) {
  const { id } = use(params);
  return <ManagedClub id={id}>{(club) => <IntroductionForm club={club} />}</ManagedClub>;
}
