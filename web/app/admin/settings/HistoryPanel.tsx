"use client";

import { Button } from "@mantine/core";
import { useEffect, useState } from "react";
import { Dialog } from "@/components/Dialog";
import { getSettingHistory, rollbackSetting, type Setting, type SettingHistory } from "@/lib/api";
import { toastError } from "@/lib/toast";
import { useFail } from "../useLoad";
import { formatTime } from "./formatTime";
import { settingValue } from "./settingValue";
import s from "./settings.module.css";

/** 설정 하나의 변경 이력. 긴 지침도 잘라 내지 않고 전체를 보여 준다. */
export function HistoryPanel({ setting, onRollback }: { setting: Setting; onRollback: (next: Setting) => void }) {
  const { key, type, label, warning, updatedAt } = setting;
  const fail = useFail();
  const [items, setItems] = useState<SettingHistory[] | null>(null);
  const [picked, setPicked] = useState<SettingHistory | null>(null);
  const [error, setError] = useState("");

  // updatedAt이 바뀌면(저장, 되돌리기) 다시 읽는다
  useEffect(() => {
    getSettingHistory(key).then(setItems, (err) => setError(fail(err, "지금은 이력을 불러오지 못했어요. 잠시 뒤 다시 열어 주세요.")));
  }, [key, updatedAt, fail]);

  async function rollback(id: string) {
    setPicked(null);
    try {
      onRollback(await rollbackSetting(key, id));
    } catch (err) {
      const message = fail(err, "지금은 되돌리지 못했어요. 잠시 뒤 다시 시도해 주세요.");
      if (message) toastError(message);
    }
  }
  const shown = (value: string | null) => {
    if (type === "SECRET") return "비밀 값은 이력에서도 보여 주지 않아요";
    if (value === null) return "비어 있어요";
    return settingValue({ type, value });
  };

  return (
    <>
      {error ? <p className={s.bad} role="alert">{error}</p> : null}
      {!items ? (error ? null : <p className={s.note} role="status">이력을 불러오고 있어요</p>) : (
        <ol className={s.history} aria-label={`${label} 변경 이력`}>
          {items.map((h, i) => (
            <li key={h.id}>
              <p className={s.note}>{h.changedAt ? `${formatTime(h.changedAt)} · ${h.changedBy} 님` : "처음 값"}{i === 0 ? " · 지금 값" : ""}</p>
              <p className={s.value}>{shown(h.value)}</p>
              {i ? <Button size="compact-md" variant="default" onClick={() => setPicked(h)}>이 값으로 되돌리기</Button> : null}
            </li>
          ))}
        </ol>
      )}
      <Dialog open={picked !== null} onClose={() => setPicked(null)} title="이 값으로 되돌릴까요?" actions={<><Button variant="default" onClick={() => setPicked(null)}>닫기</Button><Button onClick={() => rollback(picked!.id)}>되돌리기</Button></>}>
        {warning ?? `${label}: ${picked?.changedAt ? formatTime(picked.changedAt) : "처음"} 값으로 다시 저장해요.`}
      </Dialog>
    </>
  );
}
