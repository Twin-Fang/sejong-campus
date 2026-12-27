"use client";

import { Button, Switch, Textarea, TextInput } from "@mantine/core";
import { useState, type FormEvent } from "react";
import { ItemsField, toItems, type DraftItem } from "@/components/emoticon/ItemsField";
import { uploadAdminEmoticonImage, type AdminEmoticonPack, type AdminEmoticonPackInput } from "@/lib/api";
import { MAX_EMOTICONS, MIN_EMOTICONS } from "@/lib/emoticon";
import s from "../members/members.module.css";

/** 묶음 만들기와 고치기. 저장한 뒤에는 key를 바꿔 새 값으로 다시 연다 */
export function PackForm({ pack, busy, onSave }: { pack?: AdminEmoticonPack; busy: boolean; onSave: (body: AdminEmoticonPackInput) => void }) {
  const [name, setName] = useState(pack?.name ?? ""), [summary, setSummary] = useState(pack?.summary ?? ""), [maker, setMaker] = useState(pack?.maker ?? ""), [defaultPack, setDefaultPack] = useState(pack?.defaultPack ?? false);
  const [items, setItems] = useState<DraftItem[]>(pack?.emoticons.map((it) => ({ ...it, fileId: null })) ?? []), [uploading, setUploading] = useState(false);
  const min = defaultPack ? 1 : MIN_EMOTICONS, ready = !!name.trim() && !!summary.trim() && !!maker.trim() && items.length >= min && items.every((it) => it.name.trim()) && !uploading;
  function save(e: FormEvent) {
    e.preventDefault();
    if (ready) onSave({ name, summary, maker, emoticons: toItems(items), defaultPack, version: pack?.version ?? null });
  }
  return (
    <form className={s.form} onSubmit={save}>
      <TextInput label="이모티콘 이름" maxLength={20} value={name} onChange={(e) => setName(e.currentTarget.value)} />
      <Textarea label="소개" maxLength={100} autosize value={summary} onChange={(e) => setSummary(e.currentTarget.value)} />
      <TextInput label="만든 사람" maxLength={30} value={maker} onChange={(e) => setMaker(e.currentTarget.value)} />
      <Switch label="기본 이모티콘" description="받지 않아도 모든 학생이 채팅에서 써요. 그림이 8개보다 적어도 돼요." checked={defaultPack} onChange={(e) => setDefaultPack(e.currentTarget.checked)} />
      <div>
        <p>그림 {items.length}개</p>
        <span className={s.meta}>{min}개부터 {MAX_EMOTICONS}개까지, 가로와 세로가 같은 1MB 안의 PNG나 WEBP 그림을 넣고 이름을 적어 주세요. 뺀 그림도 이미 보낸 메시지에는 그대로 보여요.</span>
        <ItemsField items={items} setItems={setItems} upload={uploadAdminEmoticonImage} onUploading={setUploading} />
      </div>
      <div className={s.confirm}><Button type="submit" loading={busy} disabled={!ready}>{pack ? "저장하기" : "만들고 공개하기"}</Button></div>
    </form>
  );
}
