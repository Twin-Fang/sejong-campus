"use client";

import { Button, MultiSelect, Switch, Table } from "@mantine/core";
import { useState } from "react";
import { putAdminCampusEvent, type AdminCampusEvent, type CampusEventUpdate } from "@/lib/api";
import { ROWS } from "@/lib/buildings";
import { toast, toastError } from "@/lib/toast";
import { day } from "../notices/labels";
import { formatTime } from "../settings/formatTime";
import { useFail } from "../useLoad";
import s from "./campus.module.css";

const BUILDINGS = [...new Set(ROWS.map((b) => b.name).filter(Boolean))];
const when = (iso: string) => (iso.length > 10 ? `${day(iso)} ${iso.slice(11, 16)}` : day(iso));

/** 행사 한 줄. 켜고 끄면 바로 저장하고, 건물은 여러 개를 고른 뒤 저장한다. */
export function EventRow({ event, onSaved }: { event: AdminCampusEvent; onSaved: (next: AdminCampusEvent) => void }) {
  const { notice, buildings, start, end, hidden, updatedAt, updatedBy } = event;
  const fail = useFail();
  const [draft, setDraft] = useState<string[] | null>(null);
  const [busy, setBusy] = useState(false);

  async function save(body: CampusEventUpdate, done: string) {
    setBusy(true);
    try {
      onSaved(await putAdminCampusEvent(notice.id, body));
      setDraft(null);
      toast(done);
    } catch (err) {
      const message = fail(err, "지금은 저장하지 못했어요. 잠시 뒤 다시 시도해 주세요.");
      if (message) toastError(message);
    } finally {
      setBusy(false);
    }
  }

  return (
    <Table.Tr>
      <Table.Td className={s.when}>{when(start)}{end ? <><br />~ {when(end)}</> : null}</Table.Td>
      <Table.Td>
        <a className={s.title} href={notice.url} target="_blank" rel="noopener noreferrer">{notice.title}</a>
        {updatedAt ? <p className={s.meta}>{formatTime(updatedAt)} · {updatedBy} 님이 바꿨어요</p> : null}
      </Table.Td>
      <Table.Td>
        {/* 서버가 준 이름이 목록에 없어도 고른 값으로 보여야 한다 */}
        <MultiSelect aria-label={`${notice.title} 건물`} data={[...new Set([...BUILDINGS, ...buildings])]} value={draft ?? buildings} onChange={setDraft}
          searchable hidePickedOptions maxDropdownHeight={280} placeholder={(draft ?? buildings).length ? undefined : "건물을 정하면 지도에 보여요"} nothingFoundMessage="다른 이름으로 검색해 보세요" />
        {draft ? (
          <div className={s.acts}>
            <Button variant="default" size="compact-md" onClick={() => setDraft(null)}>취소</Button>
            <Button size="compact-md" loading={busy} onClick={() => void save({ hidden, buildings: draft }, "건물을 저장했어요")}>저장</Button>
          </div>
        ) : null}
      </Table.Td>
      <Table.Td>
        <Switch aria-label={`${notice.title} 지도에 보이기`} label={hidden ? "뺐어요" : "보여요"} checked={!hidden} disabled={busy}
          onChange={() => void save({ hidden: !hidden, buildings }, hidden ? "지도에 넣었어요" : "지도에서 뺐어요")} />
      </Table.Td>
    </Table.Tr>
  );
}
