"use client";

import { useRouter } from "next/navigation";
import { useState, type FormEvent } from "react";
import { useGoBack } from "@/components/BackLink";
import { Button } from "@/components/Button";
import { Chip } from "@/components/Chip";
import c from "@/components/community/community.module.css";
import { Sheet } from "@/components/community/Sheet";
import { Icon } from "@/components/Icon";
import { useAskLeave } from "@/components/meet/useAskLeave";
import { TextField } from "@/components/TextField";
import { createShopReview, putShopReview, uploadAttachment, uploadedUrl, type AuthorDisplay, type ShopArea, type ShopMood, type ShopReview } from "@/lib/api";
import { attempt, DISPLAYS, myLabel } from "@/lib/community";
import { useKept } from "@/lib/kept";
import { useMe } from "@/lib/me";
import { MOODS, NEARBY } from "@/lib/shop";
import { toast } from "@/lib/toast";
import { PhotoField, type Photo } from "./PhotoField";
import { ShopFind, shopInput, type Picked } from "./ShopFind";
import s from "./shop.module.css";

type Draft = { content: string; menu: string; moods: ShopMood[]; photos: Photo[]; display: AuthorDisplay };
const upload = async (file: File) => { const { id } = await uploadAttachment(file, "SHOP_REVIEW_IMAGE"); return { id, url: uploadedUrl(id) }; };

/** 맛집 추천하기. shop을 주면 가게 고르기를 건너뛰고, old를 주면 고친다. 이름 표시는 올린 뒤에 바꿀 수 없다 */
export function ReviewForm({ areas, shop, old }: { areas: ShopArea[]; shop: Picked | null; old: ShopReview | null }) {
  const me = useMe(), router = useRouter(), goBack = useGoBack(NEARBY), [place, setPlace] = useKept<Picked | null>("shop", shop), [naming, setNaming] = useState(false), [sending, setSending] = useState(false);
  const [first] = useState<Draft>({ content: old?.content ?? "", menu: old?.menu ?? "", moods: old?.moods ?? [], photos: old?.photos ?? [], display: "PARTIAL" }), [draft, setDraft] = useKept("review", first), set = (next: Partial<Draft>) => setDraft((now) => ({ ...now, ...next }));
  const { ask, dialog } = useAskLeave(draft !== first && !sending, old ? "고치지 않고 나갈까요?" : "올리지 않고 나갈까요?", "적은 내용이 사라져요.");
  // 다른 가게를 고르러 돌아가도 적은 것은 남는다
  const back = () => (place && !shop ? setPlace(null) : ask(goBack)), ready = !!draft.content.trim() && !sending;
  async function submit(e: FormEvent) {
    e.preventDefault();
    if (!ready || !place) return;
    setSending(true);
    let id = place.id;
    const body = { ...shopInput(place), content: draft.content.trim(), menu: draft.menu.trim(), moods: draft.moods, photoIds: draft.photos.map((it) => it.id), authorDisplay: draft.display };
    if (await attempt(async () => { if (old) await putShopReview(old.id, body); else ({ id } = await createShopReview(body)); })) { toast(old ? "고쳤어요" : "추천을 올렸어요"); router.replace(`${NEARBY}/${id}`); }
    else setSending(false);
  }
  return (
    <form className={s.form} onSubmit={(e) => void submit(e)}>
      <button type="button" className={`${c.back} hit`} onClick={back}><Icon name="arrow" />뒤로</button>
      {!place ? <ShopFind areas={areas} onPick={setPlace} /> : (
        <>
          <p className={s.where}>{place.address}</p>
          <h1>{place.name}</h1>
          <TextField label="한 줄로 알려 주세요" placeholder="예: 국물이 진하고 양이 많아요" maxLength={60} value={draft.content} onChange={(e) => set({ content: e.target.value })} />
          <TextField label="추천 메뉴 (안 적어도 돼요)" maxLength={20} value={draft.menu} onChange={(e) => set({ menu: e.target.value })} />
          <fieldset className={s.picks}><legend>어떤 때 좋아요? (안 골라도 돼요)</legend>{MOODS.map(({ value, label }) => <Chip key={value} selected={draft.moods.includes(value)} onClick={() => set({ moods: draft.moods.includes(value) ? draft.moods.filter((it) => it !== value) : [...draft.moods, value] })}>{label}</Chip>)}</fieldset>
          <PhotoField label="사진 (안 넣어도 돼요)" photos={draft.photos} max={5} upload={upload} onChange={(change) => setDraft((now) => ({ ...now, photos: change(now.photos) }))} />
          {old ? null : <div className={s.who}><span id="who">이름 표시</span><button type="button" aria-haspopup="dialog" aria-describedby="who" onClick={() => setNaming(true)}><span><b>{DISPLAYS.find((it) => it.value === draft.display)!.label}</b><small>{myLabel(me, draft.display)}</small></span><Icon name="down" size={20} /></button></div>}
          <div className={c.dock}><Button type="submit" variant="main" disabled={!ready}>{sending ? "올리고 있어요" : old ? "고치기" : "추천하기"}</Button></div>
        </>
      )}
      {naming ? (
        <Sheet title="이름을 어떻게 보여 줄까요?" desc="올린 뒤에는 이름 표시를 바꿀 수 없어요." onClose={() => setNaming(false)}>
          {DISPLAYS.map((it) => <button key={it.value} type="button" aria-pressed={it.value === draft.display} onClick={() => { set({ display: it.value }); setNaming(false); }}><span>{it.label}<small>{myLabel(me, it.value)}</small></span>{it.value === draft.display ? <Icon name="check" /> : null}</button>)}
        </Sheet>
      ) : null}
      {dialog}
    </form>
  );
}
