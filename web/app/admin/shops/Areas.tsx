"use client";

import { Badge, Button, Paper, TextInput } from "@mantine/core";
import { useState, type FormEvent } from "react";
import { adminShopApi, getAdminShopAreas, type ShopArea } from "@/lib/api";
import { InputModal, type Asked } from "../accounts/[id]/InputModal";
import { useAct } from "../clubs/useAct";
import m from "../members/members.module.css";
import { useLoad } from "../useLoad";

/** 가게를 나누는 구역. 숨기면 고를 수 없게 되고 그 구역의 가게는 그대로 보인다 */
export function Areas() {
  const { data: areas, error, reload } = useLoad(getAdminShopAreas), { busy, act } = useAct(), [name, setName] = useState(""), [asked, setAsked] = useState<Asked | null>(null);
  if (error) return <p role="alert">{error}</p>;
  if (!areas) return <p role="status">불러오고 있어요</p>;
  const update = async (area: ShopArea, done: string) => { const ok = await act(() => adminShopApi.updateArea(area), done); if (ok) await reload(); return ok; };
  async function add(e: FormEvent) {
    e.preventDefault();
    if (await act(() => adminShopApi.createArea(name.trim()), "구역을 더했어요")) { setName(""); await reload(); }
  }
  return (
    <Paper withBorder component="section" className={m.panel}>
      <h2>구역</h2>
      <ul className={m.list}>
        {areas.map((it) => (
          <li key={it.id} className={m.row}>
            <span><strong>{it.name}</strong> {it.hidden ? <Badge color="gray">숨겼어요</Badge> : null}</span>
            <span className={m.acts}><Button size="compact-md" variant="default" onClick={() => setAsked({ title: `${it.name}의 이름을 바꿀까요?`, desc: "이 구역의 가게에도 새 이름이 보여요.", label: "새 이름", maxLength: 20, action: "바꾸기", run: (next) => update({ ...it, name: next }, "이름을 바꿨어요") })}>이름 바꾸기</Button>
              <Button size="compact-md" variant="default" disabled={busy} onClick={() => void update({ ...it, hidden: !it.hidden }, it.hidden ? "구역을 다시 보이게 했어요" : "구역을 숨겼어요")}>{it.hidden ? "다시 보이기" : "숨기기"}</Button></span>
          </li>
        ))}
      </ul>
      <p className={m.meta}>숨긴 구역은 학생과 단체가 고를 수 없어요. 그 구역의 가게와 제휴는 구역 이름 없이 그대로 보여요.</p>
      <form className={m.search} onSubmit={(e) => void add(e)}><TextInput aria-label="새 구역 이름" placeholder="예: 성수" maxLength={20} value={name} onChange={(e) => setName(e.target.value)} /><Button type="submit" loading={busy} disabled={!name.trim()}>구역 더하기</Button></form>
      {asked ? <InputModal asked={asked} busy={busy} onClose={() => setAsked(null)} /> : null}
    </Paper>
  );
}
