"use client";

import { useEffect, useState } from "react";
import { Button } from "@/components/Button";
import { Dialog } from "@/components/Dialog";
import { ApiError, getSettingHistory, rollbackSetting, type Setting, type SettingHistory } from "@/lib/api";
import s from "../admin.module.css";
import { formatTime } from "./formatTime";

const message = (err: unknown, fallback: string) => (err instanceof ApiError ? err.message : fallback);

/** 설정 하나의 변경 이력. 긴 지침도 잘라 내지 않고 전체를 보여 준다. */
export function HistoryPanel({ setting, onRollback, onUnauthorized }: { setting: Setting; onRollback: (next: Setting) => void; onUnauthorized: () => void }) {
  const { key, type, label, warning, updatedAt } = setting;
  const [items, setItems] = useState<SettingHistory[] | null>(null);
  const [picked, setPicked] = useState<SettingHistory | null>(null);
  const [error, setError] = useState("");

  // updatedAt이 바뀌면(저장, 되돌리기) 다시 읽는다
  useEffect(() => {
    getSettingHistory(key).then(setItems, (err) => {
      if (err instanceof ApiError && err.status === 401) return onUnauthorized();
      setError(message(err, "지금은 이력을 불러오지 못했어요. 잠시 뒤 다시 열어 주세요."));
    });
  }, [key, updatedAt, onUnauthorized]);

  async function rollback(id: string) {
    setPicked(null);
    setError("");
    try {
      onRollback(await rollbackSetting(key, id));
    } catch (err) {
      if (err instanceof ApiError && err.status === 401) return onUnauthorized();
      setError(message(err, "지금은 되돌리지 못했어요. 잠시 뒤 다시 시도해 주세요."));
    }
  }
  const shown = (value: string | null) => {
    if (type === "SECRET") return "비밀 값은 이력에서도 보여 주지 않아요";
    if (value === null) return "비어 있어요";
    return type === "BOOLEAN" ? (value === "true" ? "켜짐" : "꺼짐") : value;
  };

  return (
    <>
      {error ? <p className={s.bad} role="alert">{error}</p> : null}
      {!items ? (error ? null : <p className={s.meta} role="status">이력을 불러오고 있어요</p>) : (
        <ol className={s.history} aria-label={`${label} 변경 이력`}>
          {items.map((h, i) => (
            <li key={h.id}>
              <p className={s.meta}>{h.changedAt ? `${formatTime(h.changedAt)} · ${h.changedBy} 님` : "처음 값"}{i === 0 ? " · 지금 값" : ""}</p>
              <p className={s.value}>{shown(h.value)}</p>
              {i ? <Button onClick={() => setPicked(h)}>이 값으로 되돌리기</Button> : null}
            </li>
          ))}
        </ol>
      )}
      <Dialog open={picked !== null} onClose={() => setPicked(null)} title="이 값으로 되돌릴까요?" actions={<><Button onClick={() => setPicked(null)}>닫기</Button><Button variant="danger" onClick={() => rollback(picked!.id)}>되돌리기</Button></>}>
        {warning ?? `${label}: ${picked?.changedAt ? formatTime(picked.changedAt) : "처음"} 값으로 다시 저장해요.`}
      </Dialog>
    </>
  );
}
