"use client";

import { useRouter } from "next/navigation";
import { Fragment, useState, type FormEvent } from "react";
import { useGoBack } from "@/components/BackLink";
import { Button } from "@/components/Button";
import c from "@/components/community/community.module.css";
import { Sheet } from "@/components/community/Sheet";
import { Dialog } from "@/components/Dialog";
import { Icon } from "@/components/Icon";
import { useAskLeave } from "@/components/meet/useAskLeave";
import { OfficialLogo } from "@/components/official/OfficialLogo";
import { TextField } from "@/components/TextField";
import { createAccountDeals, putAccountDeal, uploadAttachment, uploadedUrl, type OfficialProfile, type ShopArea, type ShopDeal, type ShopDealInput } from "@/lib/api";
import { attempt } from "@/lib/community";
import { useKept } from "@/lib/kept";
import { ACCOUNTS } from "@/lib/official";
import { picked, placeInput, type Picked } from "@/lib/shop";
import { toast } from "@/lib/toast";
import { seoulTime } from "@/lib/when";
import { PhotoField, type Photo } from "./PhotoField";
import { AreaPicks, KindPicks, PickedPlace, Picks, ShopFind } from "./ShopFind";
import s from "./shop.module.css";
import { usePlace } from "./usePlace";

/** 적고 있는 제휴 하나. shop이 null이면 학교 주변 매장이 아닌 제휴라 name을 적는다 */
export type DealDraft = { shop: Picked | null; name: string; areaId: string | null; photos: Photo[]; benefit: string; terms: string; dated: boolean; endsOn: string };
export const EMPTY_DEAL: DealDraft = { shop: null, name: "", areaId: null, photos: [], benefit: "", terms: "", dated: false, endsOn: "" };
/** 끝난 제휴를 다시 시작할 때는 지난 날을 비운다 */
export const toDealDraft = ({ shop, name, photo, benefit, terms, endsOn, ended }: ShopDeal): DealDraft => ({ shop: shop && picked(shop), name: shop ? "" : name, areaId: shop?.areaId ?? null, photos: photo ? [photo] : [], benefit, terms, dated: endsOn !== null, endsOn: ended ? "" : endsOn ?? "" });
export const dealInput = ({ shop, name, areaId, photos, benefit, terms, dated, endsOn }: DealDraft): ShopDealInput => ({ place: shop && placeInput({ ...shop, areaId }), name: shop ? null : name.trim(), areaId, benefit: benefit.trim(), terms: terms.trim(), endsOn: dated ? endsOn : null, photoId: photos[0]?.id ?? null });
const today = () => seoulTime(Date.now()).slice(0, 10);
export const isDealReady = ({ shop, name, benefit, dated, endsOn }: DealDraft) => !!(shop ? shop.kind : name.trim()) && !!benefit.trim() && (!dated || endsOn >= today());
/** 담은 매장의 이름. 카카오맵에서 불러와 화면에만 보인다 */
function DealName({ deal: { shop, name } }: { deal: DealDraft }) {
  const place = usePlace(shop);
  return <>{place?.name ?? shop?.query ?? name.trim()}</>;
}
const Names = ({ deals }: { deals: DealDraft[] }) => <>{deals.map((it, i) => <Fragment key={i}>{i ? ", " : ""}<DealName deal={it} /></Fragment>)}</>;
const upload = async (file: File) => { const { id } = await uploadAttachment(file, "SHOP_DEAL_IMAGE"); return { id, url: uploadedUrl(id) }; };

/** 제휴 하나를 적는 칸. 관리자 화면은 모양이 달라 함께 쓰지 않는다 */
function DealFields({ draft, areas, set, onRepick }: { draft: DealDraft; areas: ShopArea[]; set: (change: (now: DealDraft) => DealDraft) => void; /** 고칠 때는 매장을 바꿀 수 없다 */ onRepick?: () => void }) {
  const put = (next: Partial<DealDraft>) => set((now) => ({ ...now, ...next }));
  return (
    <>
      {draft.shop ? (
        <>
          <PickedPlace picked={draft.shop} onRepick={onRepick} />
          <KindPicks picked={draft.shop} onChange={(kind) => set((now) => ({ ...now, shop: now.shop && { ...now.shop, kind } }))} />
          <AreaPicks areas={areas} value={draft.areaId} onChange={(areaId) => put({ areaId })} />
        </>
      ) : <TextField label="제휴한 곳" placeholder="예: 확인극장" maxLength={60} value={draft.name} onChange={(e) => put({ name: e.target.value })} />}
      <PhotoField label="사진 (안 넣어도 돼요)" photos={draft.photos} max={1} upload={upload} onChange={(change) => set((now) => ({ ...now, photos: change(now.photos) }))} />
      <TextField label="제휴 내용" placeholder="예: 모든 메뉴 10% 할인" maxLength={40} value={draft.benefit} onChange={(e) => put({ benefit: e.target.value })} />
      <TextField label="조건 (안 적어도 돼요)" placeholder="예: 19시까지 주문하면 10%" maxLength={100} value={draft.terms} onChange={(e) => put({ terms: e.target.value })} />
      <Picks label="기간" options={[{ value: "NONE", label: "따로 없어요" }, { value: "DATE", label: "날짜 정하기" }]} value={draft.dated ? "DATE" : "NONE"} onChange={(it) => put({ dated: it === "DATE" })} />
      {draft.dated ? <TextField label="언제까지예요?" type="date" min={today()} value={draft.endsOn} onChange={(e) => put({ endsOn: e.target.value })} /> : null}
      {draft.dated && draft.endsOn && draft.endsOn < today() ? <p className={s.wrong} role="alert">오늘이나 그 뒤의 날을 골라 주세요.</p> : draft.dated ? <p className={s.hint}>끝나기 7일 전에 운영자에게 알려요. 날이 지나면 끝난 제휴로 옮겨요.</p> : null}
    </>
  );
}

const As = ({ account }: { account: OfficialProfile }) => <div className={s.as}><OfficialLogo name={account.name} url={account.logoUrl} size={40} /><span><small>공식 계정으로 올려요</small><b>{account.name}</b></span></div>;
const dealsOf = (account: OfficialProfile) => `${ACCOUNTS}/${account.id}?tab=deals`;

/** 여러 매장을 담아 한 번에 올린다 */
export function DealsForm({ account, areas }: { account: OfficialProfile; areas: ShopArea[] }) {
  const router = useRouter(), goBack = useGoBack(dealsOf(account)), [basket, setBasket] = useKept<DealDraft[]>("basket", []), [draft, setDraft] = useKept<DealDraft>("deal", EMPTY_DEAL);
  const [finding, setFinding] = useState(true), [asking, setAsking] = useState(false), [opened, setOpened] = useState(false), [sending, setSending] = useState(false);
  const ready = isDealReady(draft), all = ready ? [...basket, draft] : basket, { ask, dialog } = useAskLeave((basket.length > 0 || draft !== EMPTY_DEAL) && !sending, "올리지 않고 나갈까요?", "담은 매장과 적은 내용이 사라져요.");
  // 매장을 고르면 그 매장의 구역이 저절로 들어간다
  const pick = (shop: Picked | null) => { setDraft((now) => ({ ...now, shop, areaId: shop ? shop.areaId ?? now.areaId : null })); setFinding(false); };
  function keep() {
    if (basket.some((it) => it.shop && it.shop.placeId === draft.shop?.placeId)) return toast("이미 담은 매장이에요", "undone");
    setBasket([...basket, draft]);
    // 구역과 기간은 다음 매장도 같을 때가 많아 남긴다
    setDraft({ ...EMPTY_DEAL, areaId: draft.areaId, dated: draft.dated, endsOn: draft.endsOn });
    setFinding(true);
    toast("담았어요. 다음 매장을 골라 주세요");
    scrollTo(0, 0);
  }
  async function send() {
    setSending(true);
    if (await attempt(() => createAccountDeals(account.id, all.map(dealInput)))) { toast(`${all.length}곳을 올렸어요`); router.replace(dealsOf(account)); return; }
    setAsking(false);
    setSending(false);
  }
  const chosen = !finding, basketRow = basket.length ? <button type="button" className={s.basket} onClick={() => setOpened(true)}><Icon name="check" /><span><b>담은 매장 {basket.length}곳</b><small><Names deals={basket} /></small></span><Icon name="next" size={20} /></button> : null;
  return (
    <form className={s.form} onSubmit={(e: FormEvent) => { e.preventDefault(); if (all.length && chosen) setAsking(true); }}>
      <button type="button" className={`${c.back} hit`} onClick={() => (chosen ? setFinding(true) : ask(goBack))}><Icon name="arrow" />뒤로</button>
      <As account={account} />
      {basketRow}
      {finding ? <><ShopFind hint="카카오맵에서 학교 주변 매장을 찾아요." onPick={(key, have) => pick({ ...key, kind: have?.kind ?? null, areaId: have?.areaId ?? null, fixed: !!have })} onOther={() => pick(null)} />{basket.length ? <div className={c.dock}><Button variant="main" onClick={() => setAsking(true)}>{basket.length}곳 올리기</Button></div> : null}</> : (
        <>
          <h1>어떤 제휴예요?</h1>
          <DealFields draft={draft} areas={areas} set={setDraft} onRepick={() => setFinding(true)} />
          <div className={s.two}><Button disabled={!ready} onClick={keep}>담고 다음 매장</Button><Button type="submit" variant="danger" disabled={!ready}>{all.length > 1 ? `${all.length}곳 올리기` : "올리기"}</Button></div>
        </>
      )}
      {opened ? <Sheet title={`담은 매장 ${basket.length}곳`} onClose={() => setOpened(false)} form={<ul className={s.held}>{basket.map((it, i) => <li key={i}><span><b><DealName deal={it} /></b><small>{it.benefit}</small></span><Button onClick={() => { setBasket(basket.filter((x) => x !== it)); if (basket.length === 1) setOpened(false); }}>빼기</Button></li>)}</ul>} /> : null}
      <Dialog open={asking} onClose={() => setAsking(false)} title={`${account.name} 이름으로 ${all.length}곳을 올릴까요?`} actions={<><Button onClick={() => setAsking(false)}>닫기</Button><Button variant="danger" disabled={sending} onClick={() => void send()}>올리기</Button></>}><Names deals={all} />. 올리면 제휴 매장에 바로 보여요.</Dialog>
      {dialog}
    </form>
  );
}

/** 올린 제휴를 고친다. 끝난 제휴면 다시 시작한다 */
export function DealEditForm({ account, areas, deal }: { account: OfficialProfile; areas: ShopArea[]; deal: ShopDeal }) {
  const router = useRouter(), goBack = useGoBack(dealsOf(account)), [first] = useState(() => toDealDraft(deal)), [draft, setDraft] = useKept("deal", first), [sending, setSending] = useState(false);
  const { ask, dialog } = useAskLeave(draft !== first && !sending, "고치지 않고 나갈까요?", "적은 내용이 사라져요."), ready = isDealReady(draft) && !sending;
  async function submit(e: FormEvent) {
    e.preventDefault();
    if (!ready) return;
    setSending(true);
    if (await attempt(() => putAccountDeal(account.id, deal.id, dealInput(draft)))) { toast(deal.ended ? "제휴를 다시 시작했어요" : "고쳤어요"); router.replace(dealsOf(account)); }
    else setSending(false);
  }
  return (
    <form className={s.form} onSubmit={(e) => void submit(e)}>
      <button type="button" className={`${c.back} hit`} onClick={() => ask(goBack)}><Icon name="arrow" />뒤로</button>
      <As account={account} />
      <h1>{deal.ended ? "제휴 다시 하기" : "제휴 고치기"}</h1>
      <DealFields draft={draft} areas={areas} set={setDraft} />
      <div className={c.dock}><Button type="submit" variant="main" disabled={!ready}>{deal.ended ? "다시 하기" : "고치기"}</Button></div>
      {dialog}
    </form>
  );
}
