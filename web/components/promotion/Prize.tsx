"use client";

import { useCallback, useState, type FormEvent } from "react";
import { Button } from "@/components/Button";
import { LeaveGuard } from "@/components/LeaveGuard";
import { Skeleton, Waiting } from "@/components/Skeleton";
import { SectionFailed } from "@/components/state/AppStates";
import { TextField } from "@/components/TextField";
import { ApiError, claimGifticon, getGifticon, gifticonImageUrl, savePrizeReceiver, setGifticonUsed, type Promotion } from "@/lib/api";
import { reasonOf } from "@/lib/community";
import { atText } from "@/lib/event";
import { dayText } from "@/lib/meet";
import { toast, toastError } from "@/lib/toast";
import { useLoad } from "@/lib/useLoad";
import s from "./promotion.module.css";

type Props = { promotion: Promotion; now: number; change: (action: () => Promise<unknown>) => Promise<boolean> };

/** 당첨한 경품을 받는 곳. 기프티콘은 바로 보이고, 실물은 받을 곳을 적는다 */
export function Prize({ promotion, now, change }: Props) {
  const mine = promotion.mine!, [busy, setBusy] = useState(false), [editing, setEditing] = useState(false);
  if (mine.delivery === "GIFTICON") {
    if (mine.claimedAt) return <GifticonCard id={promotion.id} />;
    const receive = async () => { setBusy(true); await change(() => claimGifticon(promotion.id)); setBusy(false); };
    return <div className={s.act}><Button variant="main" disabled={busy} onClick={() => void receive()}>기프티콘 받기</Button></div>;
  }
  if (mine.sentAt) return <div className={s.act}><p role="status"><b>{atText(mine.sentAt, now)}에 보냈어요.</b> 적어 준 연락처와 주소는 지웠어요.</p></div>;
  if (mine.claimedAt && !editing) {
    const canEdit = mine.claimBy !== null && now < Date.parse(mine.claimBy);
    return <div className={s.act}><p role="status"><b>받을 곳을 알려 줬어요.</b> 보내면 알려 드려요.</p>{canEdit ? <Button onClick={() => setEditing(true)}>받을 곳 다시 적기</Button> : null}</div>;
  }
  return <Receiver onSave={async (body) => { const saved = await change(() => savePrizeReceiver(promotion.id, body)); if (saved) { setEditing(false); toast("받을 곳을 알려 줬어요"); } }} />;
}

function GifticonCard({ id }: { id: string }) {
  const { value, error, failure, retry } = useLoad(useCallback(() => getGifticon(id), [id]));
  const [marked, setMarked] = useState<boolean | null>(null), [busy, setBusy] = useState(false);
  if (failure instanceof ApiError && failure.status === 410) return <div className={s.act}><p role="status">{failure.message}</p></div>;
  if (error) return <SectionFailed message={error} onRetry={retry} />;
  if (!value) return <div className={`${s.gifticon} ${s.sec}`}><Waiting><p><Skeleton w="8em" /></p><strong><Skeleton w="12em" /></strong></Waiting></div>;
  const used = marked ?? value.used, code = value.code, rows = [["쓸 수 있는 곳", value.usePlace], ["쓸 수 있는 때", value.useUntil ? `${dayText(value.useUntil)}까지` : null]].filter(([, it]) => it);
  async function mark() {
    setBusy(true);
    try { await setGifticonUsed(id, !used); setMarked(!used); toast(used ? "안 쓴 것으로 되돌렸어요" : "썼다고 표시했어요", used ? "undone" : "done"); } catch (err) { toastError(reasonOf(err)); }
    setBusy(false);
  }
  const copy = () => void navigator.clipboard.writeText(code!).then(() => toast("번호를 복사했어요"), () => toastError("복사하지 못했어요. 번호를 길게 눌러 복사해 주세요."));
  return (
    <div className={s.sec}>
      <div className={s.gifticon} data-used={used || undefined}>
        <p>{value.prizeName}{used ? " · 썼어요" : ""}</p>
        {/* eslint-disable-next-line @next/next/no-img-element */}
        {code ? <strong>{code}</strong> : <img src={gifticonImageUrl(id)} alt={`${value.prizeName} 기프티콘`} />}
      </div>
      <dl className={s.facts}>{rows.map(([name, it]) => <div key={name}><dt>{name}</dt><dd>{it}</dd></div>)}</dl>
      <p className={s.rule}>나에게만 보여요. 다른 사람이 먼저 쓰면 다시 쓸 수 없으니 보내지 마세요.</p>
      <div className={s.act}>{code ? <Button onClick={copy}>번호 복사하기</Button> : null}<Button aria-pressed={used} disabled={busy} onClick={() => void mark()}>{used ? "안 쓴 것으로 되돌리기" : "썼다고 표시하기"}</Button></div>
    </div>
  );
}

function Receiver({ onSave }: { onSave: (body: { name: string; phone: string; address: string }) => Promise<void> }) {
  const [name, setName] = useState(""), [phone, setPhone] = useState(""), [address, setAddress] = useState(""), [busy, setBusy] = useState(false);
  async function submit(e: FormEvent) {
    e.preventDefault();
    setBusy(true);
    await onSave({ name: name.trim(), phone: phone.trim(), address: address.trim() });
    setBusy(false);
  }
  return (
    <div className={s.sec}>
      <LeaveGuard now={[name, phone, address]} from={["", "", ""]} />
      <h2>어디로 보낼까요?</h2>
      <p className={s.sub}>경품을 보내는 데만 쓰고, 보낸 뒤 바로 지워요.</p>
      <form className={`${s.form} ${s.sec}`} onSubmit={(e) => void submit(e)}>
        <TextField label="받는 사람" autoComplete="name" required maxLength={20} value={name} onChange={(e) => setName(e.target.value)} />
        <TextField label="연락처" type="tel" autoComplete="tel" placeholder="010-0000-0000" required maxLength={13} pattern="0[0-9\-]{8,12}" title="숫자와 줄표로 적어 주세요" value={phone} onChange={(e) => setPhone(e.target.value)} />
        <TextField label="주소" autoComplete="street-address" required maxLength={100} value={address} onChange={(e) => setAddress(e.target.value)} />
        <Button variant="main" type="submit" disabled={busy || !name.trim() || !phone.trim() || !address.trim()}>이곳으로 받기</Button>
      </form>
    </div>
  );
}
