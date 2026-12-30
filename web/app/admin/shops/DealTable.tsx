"use client";

/* eslint-disable @next/next/no-img-element -- 관리자 화면의 작은 사진이다 */
import { Badge, Button, Table } from "@mantine/core";
import { useState } from "react";
import { adminShopApi, type ShopArea, type ShopDeal } from "@/lib/api";
import { pastDateLabel } from "@/lib/notice";
import { AdminLink as Link } from "../AdminLink";
import { InputModal, type Asked } from "../accounts/[id]/InputModal";
import { useAct } from "../clubs/useAct";
import m from "../members/members.module.css";
import { DealModal } from "./DealModal";
import { HOME } from "./labels";
import { LivePlace } from "./LivePlace";
import s from "./shops.module.css";

/** 제휴의 표. 고치고, 숨기고, 되돌린다 */
export function DealTable({ deals, areas, onChange }: { deals: ShopDeal[]; areas: ShopArea[]; onChange: () => void }) {
  const { busy, act } = useAct(), [editing, setEditing] = useState<ShopDeal | null>(null), [asked, setAsked] = useState<Asked | null>(null);
  const hide = async (it: ShopDeal, reason: string | null) => { const ok = await act(() => adminShopApi.hideDeal(it.id, reason), reason ? "제휴를 숨겼어요" : "제휴를 되돌렸어요"); if (ok) onChange(); return ok; };
  return (
    <>
      <div className={m.scroll}>
        <Table className={m.table} verticalSpacing="sm" horizontalSpacing={6} withTableBorder>
          <Table.Thead><Table.Tr>{["매장", "구역", "제휴 내용", "끝나는 날", "올린 곳", "상태"].map((it) => <Table.Th key={it}>{it}</Table.Th>)}<Table.Th aria-label="할 일" /></Table.Tr></Table.Thead>
          <Table.Tbody>
            {deals.map((it) => {
              const { hiddenReason, uploader } = it.manage!;
              return (
                <Table.Tr key={it.id}>
                  <Table.Td><div className={s.name}>{it.photo ? <img className={s.photo} src={it.photo.url} alt="" loading="lazy" /> : null}{it.shop ? <Link href={`${HOME}/${it.shop.id}`}><LivePlace shop={it.shop} /></Link> : <strong>{it.name}</strong>}</div></Table.Td>
                  <Table.Td>{it.shop ? it.shop.area ?? "안 정했어요" : "그 밖의 제휴"}</Table.Td>
                  <Table.Td className={m.text}><strong>{it.benefit}</strong>{it.terms ? <><br />{it.terms}</> : null}</Table.Td>
                  <Table.Td>{it.endsOn ? pastDateLabel(it.endsOn) : "따로 없어요"}</Table.Td>
                  <Table.Td><Link href={`/admin/accounts/${it.account.id}`}>{it.account.name}</Link><br />{uploader ? <Link href={`/admin/members/${uploader.memberId}`}>{uploader.studentId} {uploader.name}</Link> : "관리자나 탈퇴한 학생"}</Table.Td>
                  <Table.Td>{hiddenReason ? <><Badge color="orange">숨겼어요</Badge><p className={s.reason}>{hiddenReason}</p></> : it.ended ? <Badge color="gray" miw="max-content">끝났어요</Badge> : <Badge color="green" miw="max-content">하고 있어요</Badge>}</Table.Td>
                  <Table.Td><div className={s.acts}><Button size="compact-md" variant="default" onClick={() => setEditing(it)}>고치기</Button>
                    {hiddenReason ? <Button size="compact-md" variant="default" disabled={busy} onClick={() => void hide(it, null)}>되돌리기</Button>
                      : <Button size="compact-md" variant="default" onClick={() => setAsked({ title: "이 제휴를 숨길까요?", desc: `학생에게 바로 보이지 않고, ${it.account.name}을 맡은 학생에게 까닭을 알려요. 언제든 되돌릴 수 있어요.`, label: "까닭", placeholder: "예: 가게와 정한 내용이 달라요", action: "숨기기", run: (reason) => hide(it, reason) })}>숨기기</Button>}
                  </div></Table.Td>
                </Table.Tr>
              );
            })}
          </Table.Tbody>
        </Table>
      </div>
      {editing ? <DealModal deal={editing} areas={areas} onClose={() => setEditing(null)} onDone={() => { setEditing(null); onChange(); }} /> : null}
      {asked ? <InputModal asked={asked} busy={busy} onClose={() => setAsked(null)} /> : null}
    </>
  );
}
