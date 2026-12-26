"use client";

/* eslint-disable @next/next/no-img-element -- 관리자 화면의 작은 사진이다 */
import { Button, FileButton, Group, Modal, Select, Switch, TextInput } from "@mantine/core";
import { useState, type FormEvent } from "react";
import { adminShopApi, getAdminOfficials, type ShopArea, type ShopDeal, type ShopDealInput, type ShopKind } from "@/lib/api";
import { prepare } from "@/lib/attachments";
import type { PlaceKey } from "@/lib/kakao";
import { useAct } from "../clubs/useAct";
import m from "../members/members.module.css";
import { useLoad } from "../useLoad";
import { LivePlace, PlacePicker } from "./LivePlace";
import { KindAndArea } from "./ShopFields";
import s from "./shops.module.css";

type Draft = { place: PlaceKey | null; kind: ShopKind | null; name: string; areaId: string | null; benefit: string; terms: string; endsOn: string; photo: { id: string; url: string } | null };

/** 제휴를 넣거나 고친다. 고칠 때는 매장과 단체를 바꾸지 않는다 */
export function DealModal({ deal, areas, onClose, onDone }: { deal: ShopDeal | null; areas: ShopArea[]; onClose: () => void; onDone: () => void }) {
  const { data: accounts } = useLoad(getAdminOfficials), { busy, act } = useAct(), [account, setAccount] = useState<string | null>(null), [near, setNear] = useState(deal ? deal.shop !== null : true);
  const [draft, setDraft] = useState<Draft>({ place: deal?.shop ?? null, kind: deal?.shop?.kind ?? null, name: deal && !deal.shop ? deal.name : "", areaId: deal?.shop?.areaId ?? null, benefit: deal?.benefit ?? "", terms: deal?.terms ?? "", endsOn: deal?.endsOn ?? "", photo: deal?.photo ?? null }), set = (next: Partial<Draft>) => setDraft((now) => ({ ...now, ...next }));
  const ready = (deal || account) && draft.benefit.trim() && (near ? draft.place && draft.kind : draft.name.trim());
  async function pick(file: File | null) {
    if (file) await act(async () => { const { id } = await adminShopApi.uploadPhoto(await prepare(file)); set({ photo: { id, url: URL.createObjectURL(file) } }); });
  }
  async function save(e: FormEvent) {
    e.preventDefault();
    const body: ShopDealInput = { place: near ? { placeId: draft.place!.placeId, query: draft.place!.query, kind: draft.kind!, areaId: draft.areaId } : null, name: near ? null : draft.name.trim(), areaId: near ? draft.areaId : null, benefit: draft.benefit.trim(), terms: draft.terms.trim(), endsOn: draft.endsOn || null, photoId: draft.photo?.id ?? null };
    if (!await act(() => (deal ? adminShopApi.updateDeal(deal.id, body) : adminShopApi.createDeal(account!, body)), deal ? "제휴를 고쳤어요" : "제휴를 넣었어요")) return;
    if (deal) return onDone();
    // 여러 매장을 이어서 넣을 때 단체와 구역, 기간은 같을 때가 많아 남긴다
    set({ place: null, kind: null, name: "", benefit: "", terms: "", photo: null });
    setNear(true);
    onDone();
  }
  return (
    <Modal opened onClose={onClose} size="lg" title={deal ? "제휴를 고칠까요?" : "제휴 넣기"} centered closeButtonProps={{ "aria-label": "닫기" }}>
      <form className={m.form} onSubmit={(e) => void save(e)}>
        {deal ? null : <Select label="단체" description="학생에게 이 단체의 이름으로 보여요" searchable data={(accounts ?? []).filter((it) => !it.stoppedAt && !it.deletedAt).map((it) => ({ value: it.id, label: it.name }))} value={account} onChange={setAccount} />}
        {deal ? null : <Switch label="학교 주변 매장이에요" description="공연, 어학처럼 학교 주변 매장이 아니면 꺼 주세요" checked={near} onChange={(e) => setNear(e.target.checked)} />}
        {!near ? <TextInput label="제휴한 곳" maxLength={60} value={draft.name} onChange={(e) => set({ name: e.target.value })} /> : !draft.place ? <PlacePicker label="매장" onPick={(place) => set({ place })} /> : (
          <>
            <Group justify="space-between"><LivePlace shop={draft.place} address />{deal ? null : <Button variant="default" onClick={() => set({ place: null })}>다른 매장 찾기</Button>}</Group>
            {deal ? <Select label="구역" clearable data={areas.filter((it) => !it.hidden || it.id === draft.areaId).map(({ id, name }) => ({ value: id, label: name }))} value={draft.areaId} onChange={(areaId) => set({ areaId })} />
              : <KindAndArea kind={draft.kind} areaId={draft.areaId} areas={areas} onKind={(kind) => set({ kind })} onArea={(areaId) => set({ areaId })} />}
          </>
        )}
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
