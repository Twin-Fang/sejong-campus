"use client";

import { Alert, Button, Group, Paper, Stack, Table } from "@mantine/core";
import { use, useCallback, useState } from "react";
import { getAdminPromotion, putPromotionImage } from "@/lib/api";
import { KIND_LABEL, CONDITIONS } from "@/lib/promotion";
import { AdminLink as Link } from "../../AdminLink";
import { useAct } from "../../clubs/useAct";
import { when } from "../../kstInput";
import s from "../../members/members.module.css";
import { useLoad } from "../../useLoad";
import { PromotionForm } from "../PromotionForm";
import { stateOf } from "../state";
import { Applicants } from "./Applicants";
import { FilePick } from "./FilePick";
import { Gifticons } from "./Gifticons";
import { Winners } from "./Winners";

/** 이벤트 하나: 기프티콘을 올리고, 응모한 학생과 받은 학생, 뽑은 기록을 본다 */
export default function AdminPromotionPage({ params }: { params: Promise<{ id: string }> }) {
  const { id } = use(params), { data, error, reload } = useLoad(useCallback(() => getAdminPromotion(id), [id])), { busy, act } = useAct(), [editing, setEditing] = useState(false);
  if (error) return <div role="alert"><p>{error}</p><Button variant="default" onClick={() => void reload()}>다시 시도하기</Button></div>;
  if (!data) return <p role="status">불러오고 있어요</p>;
  const { promotion, stage, prizes, participants, alarms, imageUrl, draws } = data, raffle = promotion.kind === "RAFFLE", kind = raffle ? "RAFFLE" : "FIRST_COME";
  if (editing) return <PromotionForm kind={kind} saved={data} onClose={() => setEditing(false)} onDone={() => { setEditing(false); void reload(); }} />;
  const gifticons = prizes.filter((it) => it.delivery === "GIFTICON"), missing = gifticons.reduce((sum, it) => sum + Math.max(0, it.quantity - it.uploaded), 0);
  const state = stateOf({ kind, stage, stopped: promotion.stoppedAt !== null, drawn: promotion.drawnAt !== null, soldOut: promotion.soldOutAt !== null });
  const count = stage === "SOON" ? `${alarms}명이 여는 알림을 신청했어요` : raffle ? `${participants}명이 응모했어요` : `${participants}명이 눌렀어요`;
  const facts = [["종류", KIND_LABEL[kind]], ["기간", `${when(promotion.startsAt)} ~ ${when(promotion.endsAt)}`], ...(promotion.announceAt ? [["발표", when(promotion.announceAt)]] : []), ["받는 기한", when(promotion.claimBy)], ["조건", promotion.condition === "NONE" ? "없음" : CONDITIONS[promotion.condition].label]];
  return (
    <Stack>
      <Link href="/admin/promotions" className={s.back}>이벤트 목록으로</Link>
      <Group justify="space-between"><div><h2 style={{ margin: 0 }}>{promotion.title}</h2><p>{state} · {count}</p></div><Button variant="default" onClick={() => setEditing(true)}>고치기</Button></Group>
      {missing && !(kind === "FIRST_COME" && stage !== "SOON") ? (
        <Alert color="orange" title={`기프티콘이 ${missing}개 모자라요`}>
          {raffle ? "발표하기 전에 올려야 당첨한 학생이 바로 받을 수 있어요." : `이대로 열리면 먼저 누른 ${promotion.stock}명까지만 받아요. 학생 화면의 인원도 ${promotion.stock}명으로 보여요.`}
        </Alert>
      ) : null}
      <Paper withBorder p="lg">
        <Table withRowBorders={false}><Table.Tbody>{facts.map(([name, value]) => <Table.Tr key={name}><Table.Th w={110}>{name}</Table.Th><Table.Td>{value}</Table.Td></Table.Tr>)}</Table.Tbody></Table>
        <Group mt="sm" align="center">
          {/* eslint-disable-next-line @next/next/no-img-element */}
          {imageUrl ? <img src={imageUrl} alt="이벤트 그림" width={200} height={100} style={{ objectFit: "cover", borderRadius: 8 }} /> : <span>그림을 올리지 않으면 캐릭터가 보여요.</span>}
          <FilePick label={imageUrl ? "그림 바꾸기" : "그림 올리기"} busy={busy} onPick={async ([file]) => { if (await act(() => putPromotionImage(id, file), "그림을 올렸어요")) await reload(); }} />
          <span>가로 1200, 세로 600</span>
        </Group>
      </Paper>
      {prizes.map((it) => it.delivery === "GIFTICON"
        ? <Gifticons key={it.id} promotionId={id} prize={it} gifticons={data.gifticons.filter((g) => g.prizeId === it.id)} locked={kind === "FIRST_COME" && stage !== "SOON"} reload={reload} />
        : <Paper key={it.id} withBorder p="lg"><h3 style={{ margin: 0 }}>{it.name} {it.quantity}명</h3><p>실물 경품이에요. {raffle ? "당첨한" : "받은"} 학생이 받을 곳을 적으면 아래에서 볼 수 있어요.</p></Paper>)}
      <Winners data={data} reload={reload} />
      {raffle ? <Applicants id={id} total={participants} /> : null}
      <Paper withBorder p="lg">
        <h3 style={{ margin: 0 }}>{raffle ? "추첨 기록" : "기록"}</h3>
        {draws.map((it) => <p key={it.drawnAt}>{when(it.drawnAt)} · {it.reason ? `${it.adminName} 님이 ${it.prizeName}의 당첨을 취소하고 다시 뽑게 했어요. 서버가 남은 ${it.candidateCount}명 가운데 ${it.winnerCount}명을 무작위로 뽑았어요. 까닭: ${it.reason}` : `서버가 응모한 ${it.candidateCount}명 가운데 ${it.winnerCount}명을 무작위로 뽑았어요`}</p>)}
        <p>{when(promotion.createdAt)} · 이벤트를 만들었어요</p>
        <p>{raffle ? "기록은 고치거나 지울 수 없어요. 학생에게는 다시 뽑은 경품과 인원, 까닭이 보여요." : "순서는 서버가 정하고 관리자가 바꿀 수 없어요."}</p>
      </Paper>
    </Stack>
  );
}
