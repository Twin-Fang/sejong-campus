"use client";

import { use, useState } from "react";
import { BackLink } from "@/components/BackLink";
import { Button } from "@/components/Button";
import c from "@/components/community/community.module.css";
import { Sheet } from "@/components/community/Sheet";
import m from "@/components/market/market.module.css";
import { TextField } from "@/components/TextField";
import { confirmClubRoster, correctClubRoster, getMyClubRoster } from "@/lib/api";
import { useKept } from "@/lib/kept";
import { dashed, PHONE } from "@/lib/phone";
import { toast, toastError } from "@/lib/toast";
import s from "../../../clubs.module.css";
import { ClubFailed } from "../../../ClubFailed";
import { ClubRowsSkeleton } from "../../../ClubSkeleton";
import { useMemberPage } from "../../../useMemberPage";

const EMPTY = "아직 비어 있어요";

/** 부원이 동아리 명부에 적힌 내 정보를 확인한다 */
export default function MyRosterPage({ params }: { params: Promise<{ id: string }> }) {
  const { id } = use(params), { found, failure, busy, run } = useMemberPage(id, getMyClubRoster);
  const [asking, setAsking] = useState(false), [text, setText] = useKept("correction", "");
  const [typed, setTyped] = useState<string | null>(null); // 고치기 전에는 저장한 번호나 다른 동아리에 적은 번호를 보인다
  if (failure) return <ClubFailed failure={failure} what="명부를" />;
  if (!found) return <ClubRowsSkeleton />;
  const { data: mine } = found, phone = typed ?? mine.phone ?? mine.suggestedPhone ?? "";
  async function send() {
    if (await run(() => correctClubRoster(id, text.trim()))) { setAsking(false); setText(""); toast("고칠 점을 보냈어요"); }
  }
  async function confirm() {
    const number = dashed(phone);
    if (!PHONE.test(number)) return toastError("전화번호를 010-0000-0000처럼 적어 주세요.");
    if (await run(() => confirmClubRoster(id, number))) { setTyped(null); toast(mine.confirmed ? "전화번호를 저장했어요" : "명부를 확인했어요"); }
  }
  return (
    <div className={s.page}>
      <BackLink className={`${c.back} hit`} home={`/clubs/${id}`} />
      <h1>내 명부 정보</h1>
      <p className={s.note}>{mine.clubName} 명부에 이렇게 적혀 있어요. 학교에서 받은 정보예요.</p>
      <dl className={s.facts}>
        {[["이름", mine.name], ["학번", mine.studentId], ["계열", mine.track], ["학과", mine.department], ["재학 상태", mine.enrollmentStatus]].map(([name, value]) => <div key={name}><dt>{name}</dt><dd>{value || EMPTY}</dd></div>)}
      </dl>
      {mine.correction ? <div className={m.tip} role="status"><strong>고칠 점을 보냈어요</strong><br />{mine.correction}</div>
        : mine.confirmed ? <p className={m.tip} role="status">확인했어요. 정보가 달라지면 고칠 점을 보내 주세요.</p> : null}
      <div className={m.form}>
        <TextField label="전화번호" type="tel" autoComplete="tel" placeholder="010-0000-0000" maxLength={20} value={phone} onChange={(e) => setTyped(e.target.value)} />
        {mine.suggestedPhone && typed === null ? <p className={s.note}>다른 동아리 명부에 적은 번호를 넣었어요. 저장하기 전에 확인해 주세요.</p> : null}
        <p className={s.note}>전화번호와 재학 상태는 동아리 운영진이 보고, 다른 부원에게는 보이지 않아요.{mine.confirmed ? null : <> &quot;맞아요&quot;를 누르면 저장하고 보여 줘요.</>}</p>
      </div>
      <div className={s.pair}>
        <Button onClick={() => setAsking(true)}>{mine.correction ? "고칠 점 다시 쓰기" : "고칠 게 있어요"}</Button>
        <Button variant="danger" disabled={busy || (mine.confirmed && dashed(phone) === (mine.phone ?? ""))} onClick={() => void confirm()}>{mine.confirmed ? "전화번호 저장하기" : "맞아요"}</Button>
      </div>
      {asking ? (
        <Sheet title="어떤 점이 달라요?" desc="동아리 운영진에게 보여요." onClose={() => setAsking(false)} action={<Button variant="danger" disabled={busy || !text.trim()} onClick={() => void send()}>보내기</Button>}
          form={<label className={m.area}>고칠 점<textarea rows={4} maxLength={200} placeholder="이번 학기에 전과해서 학과가 달라요" value={text} onChange={(e) => setText(e.target.value)} /></label>} />
      ) : null}
    </div>
  );
}
