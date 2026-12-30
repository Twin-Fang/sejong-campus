"use client";

import { Badge, Button, Table } from "@mantine/core";
import { useState } from "react";
import { adminShopApi, type AdminShopRequest } from "@/lib/api";
import { leftLabel } from "@/lib/shop";
import { AdminLink as Link } from "../AdminLink";
import { InputModal, type Asked } from "../accounts/[id]/InputModal";
import { useAct } from "../clubs/useAct";
import { fullTime } from "../members/format";
import m from "../members/members.module.css";
import { HOME } from "./labels";
import { LivePlace } from "./LivePlace";
import s from "./shops.module.css";

const STATES: Record<Exclude<AdminShopRequest["state"], "OPEN">, string> = { LISTED: "등록했어요", ENDED: "추천을 다 받지 못했어요", CLOSED: "그만뒀어요" };

/** 등록 요청의 표. 추천을 기다리지 않고 등록하거나, 까닭을 적어 내린다 */
export function RequestTable({ requests, onChange }: { requests: AdminShopRequest[]; onChange: () => void }) {
  const { busy, act } = useAct(), [asked, setAsked] = useState<Asked | null>(null);
  const change = async (action: () => Promise<unknown>, done: string) => { const ok = await act(action, done); if (ok) onChange(); return ok; };
  return (
    <>
      <div className={m.scroll}>
        <Table className={m.table} verticalSpacing="sm" horizontalSpacing="xs" withTableBorder>
          <Table.Thead><Table.Tr>{["가게", "요청한 학생", "한 줄 평", "추천", "상태"].map((it) => <Table.Th key={it}>{it}</Table.Th>)}<Table.Th aria-label="할 일" /></Table.Tr></Table.Thead>
          <Table.Tbody>
            {requests.map((it) => (
              <Table.Tr key={it.id}>
                <Table.Td className={m.text}><Link href={`${HOME}/${it.shop.id}`}><LivePlace shop={it.shop} /></Link><br />검색어: {it.shop.query}</Table.Td>
                <Table.Td><Link href={`/admin/members/${it.requester.memberId}`}>{it.requester.studentId} {it.requester.name}</Link><br />{fullTime(it.createdAt)}</Table.Td>
                <Table.Td className={m.text}>{it.content}</Table.Td>
                <Table.Td>{it.state === "OPEN" ? `${it.votes}/${it.required}` : `${it.votes}개`}</Table.Td>
                <Table.Td>{it.state === "OPEN" ? <Badge color="blue" miw="max-content">{leftLabel(it.expiresAt)}</Badge> : <Badge color={it.state === "LISTED" ? "green" : "gray"} miw="max-content">{it.closedReason ? "내렸어요" : STATES[it.state]}</Badge>}{it.closedReason ? <p className={s.reason}>{it.closedReason}</p> : null}</Table.Td>
                <Table.Td>{it.state === "OPEN" ? (
                  <div className={s.acts}>
                    <Button size="compact-md" variant="default" disabled={busy} onClick={() => void change(() => adminShopApi.list(it.shop.id), "추천 맛집으로 등록했어요")}>바로 등록</Button>
                    <Button size="compact-md" variant="default" onClick={() => setAsked({ title: "이 요청을 내릴까요?", desc: "추천받기를 바로 끝내고 요청한 학생에게 까닭을 알려요. 다른 학생이 다시 요청할 수 있어요. 다시 요청하지 못하게 하려면 가게를 숨겨 주세요.", label: "까닭", placeholder: "예: 가게가 아니에요", action: "내리기", run: (reason) => change(() => adminShopApi.closeRequest(it.id, reason), "요청을 내렸어요") })}>내리기</Button>
                  </div>) : null}
                </Table.Td>
              </Table.Tr>
            ))}
          </Table.Tbody>
        </Table>
      </div>
      {asked ? <InputModal asked={asked} busy={busy} onClose={() => setAsked(null)} /> : null}
    </>
  );
}
