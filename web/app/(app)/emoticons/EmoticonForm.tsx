"use client";

import { useRouter } from "next/navigation";
import { useState } from "react";
import { useGoBack } from "@/components/BackLink";
import { Button } from "@/components/Button";
import c from "@/components/community/community.module.css";
import s from "@/components/emoticon/emoticon.module.css";
import { ItemsField, toItems, type DraftItem } from "@/components/emoticon/ItemsField";
import { Icon } from "@/components/Icon";
import m from "@/components/market/market.module.css";
import { useAskLeave } from "@/components/meet/useAskLeave";
import { TextField } from "@/components/TextField";
import { applyEmoticonPack, putEmoticonApplication, uploadEmoticonImage, type MyEmoticonPack } from "@/lib/api";
import { attempt } from "@/lib/community";
import { EMOTICONS, MAX_EMOTICONS, MIN_EMOTICONS } from "@/lib/emoticon";
import { useKept } from "@/lib/kept";
import { toast } from "@/lib/toast";

/** 이모티콘 만들기와 고쳐서 다시 신청하기. mine을 주면 고친다 */
export function EmoticonForm({ mine }: { mine?: MyEmoticonPack }) {
  const router = useRouter();
  const [name, setName] = useKept("name", mine?.name ?? ""), [summary, setSummary] = useKept("summary", mine?.summary ?? ""), [maker, setMaker] = useKept("maker", mine?.maker ?? "");
  const [items, setItems] = useKept<DraftItem[]>("items", mine?.emoticons.map((it) => ({ ...it, fileId: null })) ?? []);
  const [original, setOriginal] = useState(false), [keepable, setKeepable] = useState(false), [uploading, setUploading] = useState(false), [sending, setSending] = useState(false);
  const [first] = useState(() => JSON.stringify([mine?.name ?? "", mine?.summary ?? "", mine?.maker ?? "", mine?.emoticons.map((it) => [it.id, it.name]) ?? []])), dirty = JSON.stringify([name, summary, maker, items.map((it) => [it.id, it.name])]) !== first;
  const goBack = useGoBack(EMOTICONS), { ask, dialog } = useAskLeave(dirty && !sending, "신청하지 않고 나갈까요?", "적은 내용과 넣은 그림이 사라져요.");
  const unnamed = items.filter((it) => !it.name.trim()).length;
  const missing = items.length < MIN_EMOTICONS ? `그림을 ${MIN_EMOTICONS - items.length}개 더 넣어 주세요` : unnamed ? `그림 ${unnamed}개의 이름을 적어 주세요` : "";
  const ready = !!name.trim() && !!summary.trim() && !!maker.trim() && !missing && original && keepable && !uploading && !sending;
  async function send(e: React.FormEvent) {
    e.preventDefault();
    if (!ready) return;
    setSending(true);
    const body = { name, summary, maker, emoticons: toItems(items), original, keepable };
    if (await attempt(() => (mine ? putEmoticonApplication(mine.id, body) : applyEmoticonPack(body)))) {
      toast(mine ? "고친 내용을 보냈어요. 다시 확인할게요." : "신청했어요. 확인하면 공개해요.");
      router.replace(`${EMOTICONS}/applications`);
    } else setSending(false);
  }
  return (
    <form className={`${c.form} ${m.form}`} onSubmit={send}>
      <button type="button" className={`${c.back} hit`} onClick={() => ask(goBack)}><Icon name="arrow" />뒤로</button>
      <h1>{mine ? "이모티콘 고치기" : "이모티콘 만들기"}</h1>
      {mine?.rejectReason ? <p className={m.error}>돌려보낸 이유: {mine.rejectReason}</p> : null}
      <TextField label="이모티콘 이름" maxLength={20} value={name} onChange={(e) => setName(e.target.value)} />
      <TextField label="소개" maxLength={100} value={summary} onChange={(e) => setSummary(e.target.value)} />
      <TextField label="만든 사람" maxLength={30} value={maker} onChange={(e) => setMaker(e.target.value)} />
      <p className={s.tip}>적은 이름이 모두에게 보여요. 별명이나 팀 이름도 좋아요.</p>
      <h2>그림 {items.length}개</h2>
      <p className={s.tip}>{MIN_EMOTICONS}개부터 {MAX_EMOTICONS}개까지, 가로와 세로가 같은 PNG나 WEBP 그림을 넣어 주세요. 하나에 1MB까지예요. 바탕이 투명하면 채팅에서 더 예뻐요.</p>
      <ItemsField items={items} setItems={setItems} upload={uploadEmoticonImage} onUploading={setUploading} />
      <h2>신청하기 전에 확인해 주세요</h2>
      <label className={s.agree}><input type="checkbox" checked={original} onChange={(e) => setOriginal(e.target.checked)} />직접 만든 그림이에요</label>
      <label className={s.agree}><input type="checkbox" checked={keepable} onChange={(e) => setKeepable(e.target.checked)} />내려도 이미 받은 학생은 계속 쓸 수 있어요</label>
      {items.length && missing ? <p className={s.tip} role="status">{missing}</p> : null}
      <div className={`${c.dock} ${s.dock}`}><Button type="submit" variant="main" disabled={!ready}>{sending ? "보내고 있어요" : mine ? "고친 내용 보내기" : "신청하기"}</Button></div>
      {dialog}
    </form>
  );
}
