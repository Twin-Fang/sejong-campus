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
import { ApiError, createShopRequest, createShopReview, getShopPlaces, putShopReview, uploadAttachment, uploadedUrl, type AuthorDisplay, type Me, type ShopArea, type ShopMood, type ShopPlace, type ShopReview } from "@/lib/api";
import { attempt, DISPLAYS, myLabel, reasonOf } from "@/lib/community";
import { useKept } from "@/lib/kept";
import { useMe } from "@/lib/me";
import { MOODS, NEARBY, placeInput, requestUrl, REQUESTS, type Picked } from "@/lib/shop";
import { toast, toastError } from "@/lib/toast";
import { PhotoField, type Photo } from "./PhotoField";
import { AreaPicks, KindPicks, PickedPlace, ShopFind } from "./ShopFind";
import s from "./shop.module.css";

type Draft = { content: string; menu: string; moods: ShopMood[]; photos: Photo[]; display: AuthorDisplay };
const upload = async (file: File) => { const { id } = await uploadAttachment(file, "SHOP_REVIEW_IMAGE"); return { id, url: uploadedUrl(id) }; };
/** 처음에 고른 이름 표시. 전에 익명으로 쓴 한 줄이 모르는 사이에 이름과 함께 보이지 않게 그때 고른 것을 따른다 */
const displayOf = (old: ShopReview | null, me: Me): AuthorDisplay => (!old ? "PARTIAL" : DISPLAYS.find((it) => myLabel(me, it.value) === old.author)?.value ?? "ANONYMOUS");
/** 이미 있는 가게면 그 가게나 추천받는 중인 요청의 주소 */
const hrefOf = (have: ShopPlace | undefined) => (have?.requestId ? `${REQUESTS}/${have.requestId}` : have?.listed && have.shopId ? `${NEARBY}/${have.shopId}` : null);

/**
 * 한 줄 평을 쓴다. shopId가 있으면 그 가게에 쓰고, 없으면 가게를 골라 추천 맛집으로 등록해 달라고 요청한다.
 * old는 그 가게에 이미 쓴 한 줄이다. shopId가 있으면 그것을 고치고(이름 표시는 바꿀 수 없다), 요청하면 그것을 고쳐 요청에 쓴다
 */
export function ReviewForm({ areas, shopId, start, old, query = "" }: { areas: ShopArea[]; shopId: string | null; /** 이미 고른 가게 */ start: Picked | null; old: ShopReview | null; /** 목록에서 찾던 말 */ query?: string }) {
  const me = useMe(), router = useRouter(), goBack = useGoBack(NEARBY), [place, setPlace] = useKept<Picked | null>("shop", start), [naming, setNaming] = useState(false), [sending, setSending] = useState(false), editing = !!shopId && !!old;
  const [first] = useState<Draft>({ content: old?.content ?? "", menu: old?.menu ?? "", moods: old?.moods ?? [], photos: old?.photos ?? [], display: displayOf(old, me) }), [draft, setDraft] = useKept("review", first), set = (next: Partial<Draft>) => setDraft((now) => ({ ...now, ...next }));
  const { ask, dialog } = useAskLeave(draft !== first && !sending, editing ? "고치지 않고 나갈까요?" : "올리지 않고 나갈까요?", "적은 내용이 사라져요.");
  // 다른 가게를 고르러 돌아가도 적은 것은 남는다
  const back = () => (place && !start ? setPlace(null) : ask(goBack)), ready = !!draft.content.trim() && !!place?.kind && !sending;
  async function submit(e: FormEvent) {
    e.preventDefault();
    if (!ready || !place) return;
    setSending(true);
    const body = { shopId, content: draft.content.trim(), menu: draft.menu.trim(), moods: draft.moods, photoIds: draft.photos.map((it) => it.id), authorDisplay: draft.display };
    try {
      if (shopId) {
        await (old ? putShopReview(old.id, body) : createShopReview(body));
        toast(editing ? "고쳤어요" : "한 줄을 올렸어요");
        router.replace(`${NEARBY}/${shopId}`);
      } else {
        const { id } = await createShopRequest(placeInput(place), body);
        toast("등록을 요청했어요. 추천을 받으면 알려 드릴게요");
        router.replace(`${REQUESTS}/${id}`);
      }
    } catch (err) {
      toastError(reasonOf(err));
      // 적는 사이에 다른 학생이 먼저 요청했으면 그 가게로 보낸다
      if (err instanceof ApiError && (err.reason === "SHOP_REQUESTED" || err.reason === "SHOP_LISTED")) await attempt(async () => { const href = hrefOf((await getShopPlaces([place.placeId]))[0]); if (href) router.replace(href); });
      setSending(false);
    }
  }
  return (
    <form className={s.form} onSubmit={(e) => void submit(e)}>
      <button type="button" className={`${c.back} hit`} onClick={back}><Icon name="arrow" />뒤로</button>
      {!place ? (
        <ShopFind start={query} hint="카카오맵에서 학교에서 3km 안의 가게를 찾아요. 24시간 안에 다른 학생의 추천을 받으면 등록해요."
          onPick={(key, have) => { const href = hrefOf(have); if (href) router.push(href); else if (have?.shopId) router.push(requestUrl(have.shopId)); else setPlace({ ...key, kind: have?.kind ?? null, areaId: have?.areaId ?? null, fixed: !!have }); }} />
      ) : (
        <>
          <h1>{editing ? "한 줄 고치기" : shopId ? "어떤 가게예요?" : "이 가게를 추천할까요?"}</h1>
          <PickedPlace picked={place} onRepick={start ? undefined : () => setPlace(null)} />
          {shopId ? null : <><KindPicks picked={place} onChange={(kind) => setPlace({ ...place, kind })} />{place.fixed ? null : <AreaPicks areas={areas} value={place.areaId} onChange={(areaId) => setPlace({ ...place, areaId })} />}</>}
          <TextField label="한 줄로 알려 주세요" placeholder="예: 국물이 진하고 양이 많아요" maxLength={60} value={draft.content} onChange={(e) => set({ content: e.target.value })} />
          <TextField label="추천 메뉴 (안 적어도 돼요)" maxLength={20} value={draft.menu} onChange={(e) => set({ menu: e.target.value })} />
          <fieldset className={s.picks}><legend>어떤 때 좋아요? (안 골라도 돼요)</legend>{MOODS.map(({ value, label }) => <Chip key={value} selected={draft.moods.includes(value)} onClick={() => set({ moods: draft.moods.includes(value) ? draft.moods.filter((it) => it !== value) : [...draft.moods, value] })}>{label}</Chip>)}</fieldset>
          <PhotoField label="사진 (안 넣어도 돼요)" photos={draft.photos} max={5} upload={upload} onChange={(change) => setDraft((now) => ({ ...now, photos: change(now.photos) }))} />
          {editing ? null : <div className={s.who}><span id="who">이름 표시</span><button type="button" aria-haspopup="dialog" aria-describedby="who" onClick={() => setNaming(true)}><span><b>{DISPLAYS.find((it) => it.value === draft.display)!.label}</b><small>{myLabel(me, draft.display)}</small></span><Icon name="down" size={20} /></button></div>}
          {shopId ? null : <p className={s.hint}>{old ? "전에 쓴 한 줄을 고쳐서 요청에 함께 보여 줘요. " : ""}24시간 안에 다른 학생의 추천을 받으면 등록하고 알려 드려요.</p>}
          <div className={c.dock}><Button type="submit" variant="main" disabled={!ready}>{sending ? "올리고 있어요" : editing ? "고치기" : shopId ? "올리기" : "등록 요청하기"}</Button></div>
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
