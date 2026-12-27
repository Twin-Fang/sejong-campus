"use client";

import { Alert, Button, Group, NumberInput, SegmentedControl, Select, Stack, Textarea, TextInput } from "@mantine/core";
import { useState, type FormEvent } from "react";
import { createPromotion, putPromotion, type AdminPromotion, type PrizeDelivery, type PrizeInput, type PromotionCondition, type PromotionInput, type PromotionKind } from "@/lib/api";
import { toast, toastError } from "@/lib/toast";
import { toInput, toIso } from "../kstInput";
import { useFail } from "../useLoad";

const TAX_LINE = 50_000;
const NEW_PRIZE: PrizeInput = { id: null, name: "", quantity: 1, price: 0, delivery: "GIFTICON", usePlace: "", useUntil: "" };
/** 화면에서만 쓰는 번호. 경품을 빼도 다른 줄의 입력이 섞이지 않게 한다 */
type Row = PrizeInput & { key: number };

/** 경품 추첨이나 선착순을 만들고 고친다. 열린 뒤에 바꿀 수 없는 것은 서버가 막고 까닭을 알려 준다 */
export function PromotionForm({ kind, saved, onDone, onClose }: { kind: Exclude<PromotionKind, "CREDIT">; saved: AdminPromotion | null; onDone: (id: string) => void; onClose: () => void }) {
  const fail = useFail(), [busy, setBusy] = useState(false), raffle = kind === "RAFFLE", before = saved?.promotion;
  const [title, setTitle] = useState(before?.title ?? ""), [description, setDescription] = useState(before?.description ?? ""), [condition, setCondition] = useState<PromotionCondition>(before?.condition ?? "NONE");
  const [times, setTimes] = useState({ startsAt: toInput(before?.startsAt ?? ""), endsAt: toInput(before?.endsAt ?? ""), announceAt: toInput(before?.announceAt ?? ""), claimBy: toInput(before?.claimBy ?? "") });
  const [prizes, setPrizes] = useState<Row[]>(() => (saved?.prizes ?? [NEW_PRIZE]).map((it, key) => ({ id: it.id, name: it.name, quantity: it.quantity, price: it.price, delivery: it.delivery, usePlace: it.usePlace ?? "", useUntil: it.useUntil ?? "", key })));
  const time = (name: keyof typeof times, label: string, description?: string) =>
    <TextInput label={label} description={description} inputWrapperOrder={["label", "input", "description", "error"]} type="datetime-local" required value={times[name]} onChange={(e) => setTimes({ ...times, [name]: e.target.value })} />;
  const change = (key: number, patch: Partial<PrizeInput>) => setPrizes((all) => all.map((it) => (it.key === key ? { ...it, ...patch } : it)));
  async function save(e: FormEvent) {
    e.preventDefault();
    setBusy(true);
    const body: PromotionInput = {
      kind, title, description, condition, startsAt: toIso(times.startsAt), endsAt: toIso(times.endsAt), announceAt: raffle ? toIso(times.announceAt) : null, claimBy: toIso(times.claimBy),
      prizes: prizes.map(({ id, name, quantity, price, delivery, usePlace, useUntil }) => ({ id, name, quantity, price, delivery, usePlace: usePlace || null, useUntil: useUntil || null })),
    };
    try {
      const id = before ? (await putPromotion(before.id, body), before.id) : await createPromotion(body);
      toast(before ? "저장했어요" : "이벤트를 올렸어요. 기프티콘을 올려 주세요.");
      onDone(id);
    } catch (err) {
      toastError(fail(err, "지금은 저장하지 못했어요. 잠시 뒤 다시 시도해 주세요."));
      setBusy(false);
    }
  }
  return (
    <form onSubmit={(e) => void save(e)}>
      <Stack maw={820}>
        <TextInput label="이름" required maxLength={40} placeholder="예: 겨울방학 커피 추첨" value={title} onChange={(e) => setTitle(e.target.value)} />
        <Textarea label="설명과 유의 사항" maxLength={300} autosize minRows={2} value={description} onChange={(e) => setDescription(e.target.value)} />
        <Group grow align="start">{time("startsAt", "시작하는 때")}{time("endsAt", "끝나는 때")}</Group>
        <Group grow align="start">
          {raffle ? time("announceAt", "발표하는 때", "이때 서버가 저절로 뽑고 모두에게 알려요") : null}
          {time("claimBy", "경품을 받는 기한", raffle ? "지나면 남은 응모자 가운데 다시 뽑을 수 있어요" : "실물 경품을 받을 곳을 적는 기한이에요. 기프티콘은 누르면 바로 줘요")}
        </Group>
        <div>
          <p>{raffle ? "응모 조건" : "받을 수 있는 조건"}</p>
          <SegmentedControl aria-label={raffle ? "응모 조건" : "받을 수 있는 조건"} mt={6} value={condition} onChange={(next) => setCondition(next as PromotionCondition)}
            data={[{ value: "NONE", label: "없음" }, { value: "SAVE_NOTICE", label: "공지 저장하기" }, { value: "WRITE_POST", label: "게시판에 글 쓰기" }, { value: "MAKE_MEET", label: "약속 정하기" }]} />
          <p style={{ marginTop: 6 }}>크레딧을 쓰는 일은 조건으로 고를 수 없어요. 충전한 크레딧으로 응모하는 셈이 되기 때문이에요.</p>
        </div>
        {prizes.map((it, i) => (
          <fieldset key={it.key} style={{ margin: 0, padding: 16, border: "1px solid var(--mantine-color-default-border)", borderRadius: 8 }}>
            <legend>경품 {i + 1}</legend>
            <Group align="end" grow preventGrowOverflow={false}>
              <TextInput label="이름" required maxLength={40} value={it.name} onChange={(e) => change(it.key, { name: e.target.value })} />
              <NumberInput label="인원" w={90} min={1} max={1000} allowDecimal={false} value={it.quantity} onChange={(next) => change(it.key, { quantity: Number(next) })} />
              <NumberInput label="한 개 값(원)" w={130} min={0} max={100000000} allowDecimal={false} thousandSeparator="," value={it.price} onChange={(next) => change(it.key, { price: Number(next) })} />
              <Select label="주는 방법" w={150} allowDeselect={false} disabled={it.id !== null} data={[{ value: "GIFTICON", label: "기프티콘" }, { value: "SHIPPING", label: "실물 보내기" }]} value={it.delivery} onChange={(next) => change(it.key, { delivery: next as PrizeDelivery })} />
            </Group>
            <Group align="end" grow mt="sm">
              {it.delivery === "GIFTICON" ? <><TextInput label="쓸 수 있는 곳" maxLength={100} value={it.usePlace ?? ""} onChange={(e) => change(it.key, { usePlace: e.target.value })} /><TextInput label="마지막으로 쓸 수 있는 날" type="date" required value={it.useUntil ?? ""} onChange={(e) => change(it.key, { useUntil: e.target.value })} /></> : null}
              {prizes.length > 1 ? <Button variant="default" onClick={() => setPrizes(prizes.filter((other) => other.key !== it.key))}>경품 {i + 1} 빼기</Button> : null}
            </Group>
          </fieldset>
        ))}
        <Group><Button variant="default" disabled={prizes.length >= 10} onClick={() => setPrizes([...prizes, { ...NEW_PRIZE, key: Math.max(...prizes.map((it) => it.key)) + 1 }])}>경품 더하기</Button></Group>
        {prizes.some((it) => it.price > TAX_LINE) ? <Alert color="gray" title="세금을 확인해 주세요">5만 원이 넘는 경품은 세금 신고가 필요할 수 있어요. 그대로 올릴 수 있어요.</Alert> : null}
        <p>{raffle ? "응모가 시작되면 경품과 인원을 줄일 수 없어요." : "선착순은 열리기 15초 전부터 경품을 바꿀 수 없어요. 올린 기프티콘보다 많이 나가지 않아요."} 공식 규칙과 Apple, Google 안내는 저절로 붙어요.</p>
        <Group><Button type="submit" loading={busy}>{before ? "저장하기" : "이벤트 올리기"}</Button><Button variant="default" onClick={onClose}>닫기</Button></Group>
      </Stack>
    </form>
  );
}
