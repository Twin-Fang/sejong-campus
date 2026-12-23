"use client";

import { useId, useState } from "react";
import { Chip } from "@/components/Chip";
import { Button } from "@/components/Button";
import { ApiError, putAdminCampusEvent, type AdminCampusEvent, type CampusEventUpdate } from "@/lib/api";
import { ROWS } from "@/lib/buildings";
import { toast } from "@/lib/toast";
import a from "../admin.module.css";
import { day } from "../notices/labels";
import { formatTime } from "../settings/formatTime";
import s from "./campus.module.css";

const BUILDINGS = ROWS.map((b) => b.name).filter(Boolean);
const when = (iso: string) => (iso.length > 10 ? `${day(iso)} ${iso.slice(11, 16)}` : day(iso));

/** 행사 한 줄. 켜고 끄면 바로 저장하고, 건물은 여러 개를 고른 뒤 저장한다. */
export function EventRow({ event, onSaved, onUnauthorized }: { event: AdminCampusEvent; onSaved: (next: AdminCampusEvent) => void; onUnauthorized: () => void }) {
  const { notice, buildings, start, end, hidden, updatedAt, updatedBy } = event;
  const [draft, setDraft] = useState<string[] | null>(null);
  const [busy, setBusy] = useState(false);
  const titleId = useId();

  async function save(body: CampusEventUpdate, done: string) {
    setBusy(true);
    try {
      onSaved(await putAdminCampusEvent(notice.id, body));
      setDraft(null);
      toast(done);
    } catch (err) {
      if (err instanceof ApiError && err.status === 401) return onUnauthorized();
      toast(err instanceof ApiError ? err.message : "지금은 저장하지 못했어요. 잠시 뒤 다시 시도해 주세요.");
    } finally {
      setBusy(false);
    }
  }
  const toggle = (name: string) => setDraft((now) => (now!.includes(name) ? now!.filter((n) => n !== name) : [...now!, name]));

  return (
    <li className={s.event}>
      <div className={s.head}>
        <div>
          <p className={s.when}>{when(start)}{end ? ` ~ ${when(end)}` : ""}</p>
          <a className={s.title} id={titleId} href={notice.url} target="_blank" rel="noopener noreferrer">{notice.title}</a>
        </div>
        <div className={a.onoff}>
          <button type="button" className={a.switch} role="switch" aria-checked={!hidden} aria-labelledby={titleId} disabled={busy}
            onClick={() => void save({ hidden: !hidden, buildings }, hidden ? "지도에 넣었어요" : "지도에서 뺐어요")}><span /></button>
          {hidden ? "뺐어요" : "보여요"}
        </div>
      </div>
      {draft ? (
        <>
          <div className={a.chips} role="group" aria-label="행사가 열리는 건물">
            {BUILDINGS.map((name) => (
              <Chip key={name} selected={draft.includes(name)} onClick={() => toggle(name)}>{name}</Chip>
            ))}
          </div>
          <div className={s.acts}>
            <Button onClick={() => setDraft(null)}>닫기</Button>
            <Button variant="main" disabled={busy} onClick={() => void save({ hidden, buildings: draft }, "건물을 저장했어요")}>저장하기</Button>
          </div>
        </>
      ) : (
        <p className={s.buildings}>
          {buildings.length ? buildings.join(" · ") : "건물을 정하면 지도에 보여요"}
          <button type="button" className={a.textButton} onClick={() => setDraft(buildings)}>건물 고치기</button>
        </p>
      )}
      {updatedAt ? <p className={a.meta}>{formatTime(updatedAt)} · {updatedBy} 님이 바꿨어요</p> : null}
    </li>
  );
}
