"use client";

/* eslint-disable @next/next/no-img-element -- 관리자 화면의 작은 사진이다 */
import { Button, FileButton, Group, Modal, Select, TextInput } from "@mantine/core";
import { useEffect, useState, type FormEvent } from "react";
import { adminShopApi, getAdminOfficials, getAdminShops, type AdminShop, type ShopArea, type ShopDeal, type ShopDealInput } from "@/lib/api";
import { prepare } from "@/lib/attachments";
import { useAct } from "../clubs/useAct";
import m from "../members/members.module.css";
import { useLoad } from "../useLoad";
import s from "./shops.module.css";

const NONE = "NONE";
type Draft = { shopId: string; name: string; areaId: string | null; benefit: string; terms: string; endsOn: string; photo: { id: string; url: string } | null };

const labelOf = ({ shop }: AdminShop) => `${shop.name} · ${shop.address}`;

/** 매장 하나를 이름으로 찾아 고른다. 학교 주변 매장이 아니면 "OTHER"를 준다 */
function ShopPicker({ onPick }: { onPick: (shop: AdminShop | "OTHER" | null) => void }) {
  const [query, setQuery] = useState(""), [found, setFound] = useState<AdminShop[]>([]), [chosen, setChosen] = useState<AdminShop | null>(null), word = query.trim(), done = chosen !== null && word === labelOf(chosen);
  useEffect(() => {
    if (!word || done) return;
    let alive = true;
    const id = setTimeout(() => getAdminShops({ query: word }).then(({ content }) => { if (alive) setFound(content.filter((it) => !it.hiddenReason)); }, () => {}), 250);
    return () => { alive = false; clearTimeout(id); };
  }, [word, done]);
  // 고른 매장은 다시 찾아도 목록에 남아 있어야 이름이 보인다
  const shops = chosen && !found.some((it) => it.shop.id === chosen.shop.id) ? [chosen, ...found] : found;
  function pick(id: string | null) {
    const shop = shops.find((it) => it.shop.id === id) ?? null;
    setChosen(shop);
    onPick(id === NONE ? "OTHER" : shop);
  }
  return (
    <Select label="매장" description="목록에 없으면 가게 탭에서 먼저 넣어 주세요" placeholder="이름을 적으면 찾아요" searchable clearable searchValue={query} onSearchChange={setQuery} filter={({ options }) => options}
      data={[...shops.map((it) => ({ value: it.shop.id, label: labelOf(it) })), { value: NONE, label: "학교 주변 매장이 아니에요 (공연, 어학 등)" }]} onChange={pick} />
  );
}

/** 제휴를 넣거나 고친다. 고칠 때는 매장과 단체를 바꾸지 않는다 */
export function DealModal({ deal, areas, onClose, onDone }: { deal: ShopDeal | null; areas: ShopArea[]; onClose: () => void; onDone: () => void }) {
  const { data: accounts } = useLoad(getAdminOfficials), { busy, act } = useAct(), [account, setAccount] = useState<string | null>(null), [near, setNear] = useState(deal ? deal.shop !== null : true), [round, setRound] = useState(0);
  const [draft, setDraft] = useState<Draft>({ shopId: deal?.shop?.id ?? "", name: deal && !deal.shop ? deal.name : "", areaId: deal?.shop?.areaId ?? null, benefit: deal?.benefit ?? "", terms: deal?.terms ?? "", endsOn: deal?.endsOn ?? "", photo: deal?.photo ?? null }), set = (next: Partial<Draft>) => setDraft((now) => ({ ...now, ...next }));
  const ready = (deal || account) && draft.benefit.trim() && (near ? draft.shopId : draft.name.trim());
  async function pick(file: File | null) {
    if (file) await act(async () => { const { id } = await adminShopApi.uploadPhoto(await prepare(file)); set({ photo: { id, url: URL.createObjectURL(file) } }); });
  }
  async function save(e: FormEvent) {
    e.preventDefault();
    const body: ShopDealInput = { shopId: near ? draft.shopId : null, newShop: null, name: near ? null : draft.name.trim(), areaId: near ? draft.areaId : null, benefit: draft.benefit.trim(), terms: draft.terms.trim(), endsOn: draft.endsOn || null, photoId: draft.photo?.id ?? null };
    if (!await act(() => (deal ? adminShopApi.updateDeal(deal.id, body) : adminShopApi.createDeal(account!, body)), deal ? "제휴를 고쳤어요" : "제휴를 넣었어요")) return;
    if (deal) return onDone();
    // 여러 매장을 이어서 넣을 때 단체와 구역, 기간은 같을 때가 많아 남긴다
    set({ shopId: "", name: "", benefit: "", terms: "", photo: null });
    setNear(true);
    setRound(round + 1);
    onDone();
  }
  return (
    <Modal opened onClose={onClose} size="lg" title={deal ? `${deal.name}의 제휴를 고칠까요?` : "제휴 넣기"} centered closeButtonProps={{ "aria-label": "닫기" }}>
      <form className={m.form} onSubmit={(e) => void save(e)}>
        {deal ? null : <Select label="단체" description="학생에게 이 단체의 이름으로 보여요" searchable data={(accounts ?? []).filter((it) => !it.stoppedAt && !it.deletedAt).map((it) => ({ value: it.id, label: it.name }))} value={account} onChange={setAccount} />}
        {/* 하나를 넣으면 새로 그려 비운다 */}
        {deal ? null : <ShopPicker key={round} onPick={(it) => { const shop = it === "OTHER" ? null : it?.shop; setNear(it !== "OTHER"); set({ shopId: shop?.id ?? "", ...(shop?.areaId && { areaId: shop.areaId }) }); }} />}
        {near ? <Select label="구역" clearable data={areas.filter((it) => !it.hidden || it.id === draft.areaId).map(({ id, name }) => ({ value: id, label: name }))} value={draft.areaId} onChange={(areaId) => set({ areaId })} /> : <TextInput label="제휴한 곳" maxLength={60} value={draft.name} onChange={(e) => set({ name: e.target.value })} />}
        <TextInput label="제휴 내용" placeholder="예: 모든 메뉴 10% 할인" maxLength={40} value={draft.benefit} onChange={(e) => set({ benefit: e.target.value })} />
        <TextInput label="조건 (안 적어도 돼요)" placeholder="예: 19시까지 주문하면 10%" maxLength={100} value={draft.terms} onChange={(e) => set({ terms: e.target.value })} />
        <TextInput label="끝나는 날 (비워 두면 기간이 없어요)" type="date" value={draft.endsOn} onChange={(e) => set({ endsOn: e.target.value })} />
        <Group>{draft.photo ? <img className={s.photo} src={draft.photo.url} alt="고른 사진" /> : null}<FileButton accept="image/jpeg,image/png,image/webp" onChange={(file) => void pick(file)}>{(props) => <Button {...props} variant="default" loading={busy}>{draft.photo ? "사진 바꾸기" : "사진 고르기"}</Button>}</FileButton>{draft.photo ? <Button variant="default" onClick={() => set({ photo: null })}>사진 빼기</Button> : null}</Group>
        {deal ? <p className={m.meta}>고치면 {deal.account.name}을 맡은 학생에게 알려요.{deal.ended ? " 끝난 제휴는 다시 시작해요." : ""}</p> : <p className={m.meta}>넣고 나면 이어서 다음 매장을 넣을 수 있어요.</p>}
        <div className={m.confirm}><Button variant="default" onClick={onClose}>닫기</Button><Button type="submit" loading={busy} disabled={!ready}>{deal ? "고치기" : "넣기"}</Button></div>
      </form>
    </Modal>
  );
}
