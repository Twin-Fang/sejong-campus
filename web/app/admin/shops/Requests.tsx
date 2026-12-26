"use client";

import { Button, NumberInput, SegmentedControl } from "@mantine/core";
import { useCallback, useState, type FormEvent } from "react";
import { getAdminShopRequests, getSettings, putSetting } from "@/lib/api";
import { useAct } from "../clubs/useAct";
import { PagedList } from "../members/PagedList";
import { useLoad } from "../useLoad";
import { RequestTable } from "./RequestTable";
import s from "./shops.module.css";

const REQUIRED = "shop.required-votes";
const loadRequired = async () => (await getSettings()).find((it) => it.key === REQUIRED)!;

/** 등록에 필요한 추천 수. 설정 화면의 값과 같고, 바뀐 기록도 거기에 남는다 */
function Required({ onDone }: { onDone: () => void }) {
  const { data, reload } = useLoad(loadRequired), { busy, act } = useAct(), [draft, setDraft] = useState<string | null>(null), value = draft ?? data?.value ?? "";
  async function save(e: FormEvent) {
    e.preventDefault();
    if (await act(() => putSetting(REQUIRED, value), "추천 수를 바꿨어요")) { await reload(); setDraft(null); onDone(); }
  }
  if (!data) return null;
  return <form className={s.required} onSubmit={(e) => void save(e)}><NumberInput label="등록에 필요한 추천 수" description="추천받는 중인 가게에도 바로 적용해요. 줄이면 이미 채운 가게를 바로 등록해요" min={1} max={1000} allowDecimal={false} allowNegative={false} value={value} onChange={(next) => setDraft(String(next))} /><Button type="submit" loading={busy} disabled={!value || value === data.value}>저장하기</Button></form>;
}

/** 학생이 추천 맛집으로 등록해 달라고 한 요청 */
export function Requests() {
  const [open, setOpen] = useState(true), [version, setVersion] = useState(0), load = useCallback((page: number) => getAdminShopRequests(open, page), [open]);
  return (
    <>
      <Required onDone={() => setVersion(version + 1)} />
      <SegmentedControl aria-label="요청의 상태" my="md" value={open ? "open" : "done"} onChange={(next) => setOpen(next === "open")} data={[{ value: "open", label: "추천받는 중" }, { value: "done", label: "끝난 요청" }]} />
      <PagedList key={`${open} ${version}`} load={load} unit="건" empty={open ? "추천받는 중인 가게가 없어요" : "아직 비어 있어요"}>{(rows, reload) => <RequestTable requests={rows} onChange={reload} />}</PagedList>
    </>
  );
}
