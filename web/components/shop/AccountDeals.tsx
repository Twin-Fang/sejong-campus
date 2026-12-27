"use client";

import Link from "next/link";
import { useCallback, useState } from "react";
import { Button } from "@/components/Button";
import c from "@/components/community/community.module.css";
import { Dialog } from "@/components/Dialog";
import { SectionFailed } from "@/components/state/AppStates";
import ui from "@/components/ui.module.css";
import { deleteAccountDeal, endAccountDeal, getAccountDeals, type ShopDeal } from "@/lib/api";
import { attempt } from "@/lib/community";
import { ACCOUNTS } from "@/lib/official";
import { toast } from "@/lib/toast";
import { useLoad } from "@/lib/useLoad";
import { DealList } from "./DealList";
import { DealCard } from "./Rows";
import s from "./shop.module.css";

/** 단체 프로필의 제휴 탭. 맡은 학생은 여기에서 올리고 고친다 */
export function AccountDeals({ id, managed }: { id: string; managed: boolean }) {
  const { value, error, retry } = useLoad(useCallback(() => getAccountDeals(id), [id])), [asking, setAsking] = useState<{ deal: ShopDeal; what: "end" | "delete" } | null>(null), [busy, setBusy] = useState(false), home = `${ACCOUNTS}/${id}/deals`;
  if (error) return <SectionFailed className={c.none} message={`제휴를 불러오지 못했어요. ${error}`} onRetry={retry} />;
  if (!value) return null;
  if (!managed) return <DealList deals={value} empty="매장과 제휴를 맺으면 여기에서 볼 수 있어요." />;
  async function run() {
    const { deal, what } = asking!;
    setBusy(true);
    if (await attempt(() => (what === "end" ? endAccountDeal(id, deal.id) : deleteAccountDeal(id, deal.id)))) { toast(what === "end" ? "제휴를 끝냈어요" : "제휴를 지웠어요"); retry(); }
    setAsking(null);
    setBusy(false);
  }
  const rows = (deals: ShopDeal[]) => (
    <ul className={s.rows}>
      {deals.map((it) => (
        <li key={it.id}>
          <DealCard deal={it} />
          {it.manage?.hiddenReason ? <p className={s.hidden}>세종캠퍼스에서 숨겨 학생에게 보이지 않아요. 까닭: {it.manage.hiddenReason}</p> : null}
          <div className={s.manage}>
            <small>{it.manage?.uploader ? `${it.manage.uploader.name} 님이 올렸어요` : "세종캠퍼스나 탈퇴한 학생이 올렸어요"}</small>
            <Link href={`${home}/${it.id}`} className={ui.btn}>{it.ended ? "다시 하기" : "고치기"}</Link>
            {it.ended ? <Button onClick={() => setAsking({ deal: it, what: "delete" })}>지우기</Button> : <Button onClick={() => setAsking({ deal: it, what: "end" })}>끝내기</Button>}
          </div>
        </li>
      ))}
    </ul>
  );
  const now = value.filter((it) => !it.ended), ended = value.filter((it) => it.ended);
  return (
    <>
      <Link href={`${home}/new`} className={`${ui.btn} ${ui.danger} ${s.post}`}>제휴 올리기</Link>
      {now.length ? rows(now) : <p className={c.none}>매장과 맺은 제휴를 올리면 학교 주변의 제휴 매장에 보여요.</p>}
      {ended.length ? <section className={s.group}><h2>끝난 제휴</h2>{rows(ended)}</section> : null}
      <Dialog open={asking !== null} onClose={() => setAsking(null)} title={asking?.what === "delete" ? "제휴를 지울까요?" : "제휴를 지금 끝낼까요?"} actions={<><Button onClick={() => setAsking(null)}>닫기</Button><Button variant="danger" disabled={busy} onClick={() => void run()}>{asking?.what === "delete" ? "지우기" : "끝내기"}</Button></>}>
        {asking?.what === "delete" ? "끝난 제휴에서도 사라지고 되돌릴 수 없어요." : "바로 끝난 제휴로 옮겨요. 나중에 다시 할 수 있어요."}
      </Dialog>
    </>
  );
}
