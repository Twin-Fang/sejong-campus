"use client";

import { useEffect, useId, useState, type FormEvent } from "react";
import { Chip } from "@/components/Chip";
import { Button } from "@/components/Button";
import { Dialog } from "@/components/Dialog";
import { HISTORY_READY, ApiError, putSetting, type Setting } from "@/lib/api";
import s from "../admin.module.css";
import { formatTime } from "./formatTime";
import { HistoryPanel } from "./HistoryPanel";

/** 설정 한 줄. 설정 이름은 모르고 type만 보고 입력 칸을 그린다. */
export function SettingRow({ setting, onSaved, onUnauthorized }: { setting: Setting; onSaved: (next: Setting, done?: string) => void; onUnauthorized: () => void }) {
  const { key, type, label, description, value, configured, options, min, max, warning, updatedAt, updatedBy } = setting;
  const initial = value ?? "";
  const [draft, setDraft] = useState(initial);
  const [busy, setBusy] = useState(false);
  const [confirm, setConfirm] = useState(false);
  const [history, setHistory] = useState(false);
  const [result, setResult] = useState<{ text: string; bad?: boolean } | null>(null);
  const labelId = useId();
  const dirty = draft !== initial;

  // ponytail: 새로 고침과 창 닫기만 막는다. 앱 안의 링크 이동까지 막아야 하면 그때 더한다
  useEffect(() => {
    if (!dirty) return;
    const warn = (e: BeforeUnloadEvent) => e.preventDefault();
    addEventListener("beforeunload", warn);
    return () => removeEventListener("beforeunload", warn);
  }, [dirty]);

  function edit(next: string) {
    setDraft(next);
    setResult(null);
  }
  async function save() {
    setConfirm(false);
    setBusy(true);
    setResult(null);
    try {
      const next = await putSetting(key, draft);
      setDraft(next.value ?? "");
      setResult({ text: "저장했어요" });
      onSaved(next);
    } catch (err) {
      if (err instanceof ApiError && err.status === 401) return onUnauthorized();
      setResult({ text: err instanceof ApiError ? err.message : "지금은 저장하지 못했어요. 잠시 뒤 다시 시도해 주세요.", bad: true });
    } finally {
      setBusy(false);
    }
  }
  function rolledBack(next: Setting) {
    setDraft(next.value ?? "");
    setResult({ text: "되돌렸어요" });
    onSaved(next, "되돌렸어요");
  }
  function submit(e: FormEvent) {
    e.preventDefault();
    if (busy || !dirty) return;
    if (warning) setConfirm(true);
    else save();
  }

  const common = { className: s.input, value: draft, "aria-labelledby": labelId };
  // SELECT는 이 칩으로만 고르고, TEXT는 잘못 적지 않게 눌러서 채운다
  const chips = (
    <div className={s.chips} role="group" aria-labelledby={labelId}>
      {options.map((o) => <Chip key={o} selected={o === draft} onClick={() => edit(o)}>{o}</Chip>)}
    </div>
  );
  return (
    <div className={type === "LONG_TEXT" ? `${s.row} ${s.wide}` : s.row} id={`setting-${key}`}>
      <div>
        <p className={s.label} id={labelId}>{label}</p>
        <p className={s.desc}>{description}</p>
      </div>
      <form noValidate onSubmit={submit}>
        <div className={s.control}>
          {type === "LONG_TEXT" ? (
            <textarea {...common} onChange={(e) => edit(e.target.value)} />
          ) : type === "SELECT" ? (
            chips
          ) : type === "BOOLEAN" ? (
            <div className={s.onoff}>
              <button type="button" className={s.switch} role="switch" aria-checked={draft === "true"} aria-labelledby={labelId} onClick={() => edit(draft === "true" ? "false" : "true")}><span /></button>
              {draft === "true" ? "켜짐" : "꺼짐"}
            </div>
          ) : (
            <input
              {...common}
              type={type === "NUMBER" ? "number" : type === "SECRET" ? "password" : "text"}
              min={min ?? undefined}
              max={max ?? undefined}
              autoComplete={type === "SECRET" ? "new-password" : "off"}
              placeholder={type !== "SECRET" ? undefined : configured ? "새 값으로 바꾸려면 적어 주세요" : "값을 적어 주세요"}
              onChange={(e) => edit(e.target.value)}
            />
          )}
          <Button type="submit" className={dirty ? s.save : s.saveHidden} disabled={busy}>{busy ? "저장하고 있어요" : "저장"}</Button>
        </div>
        {type === "TEXT" && options.length ? <div className={s.suggest}>{chips}</div> : null}
        {dirty ? <p className={s.msg}>아직 저장 전이에요. 저장해야 반영돼요.</p> : null}
        <p className={s.meta}>
          {type === "SECRET" ? (configured ? "등록했어요 · " : "아직 등록하기 전이에요 · ") : ""}
          {type === "NUMBER" ? `${min}부터 ${max}까지 · ` : ""}
          {updatedAt ? `${formatTime(updatedAt)} · ${updatedBy} 님이 바꿨어요` : "아직 바꾼 적이 없어요"}
        </p>
        {result ? <p className={result.bad ? s.bad : s.msg} role={result.bad ? "alert" : "status"}>{result.text}</p> : null}
        {HISTORY_READY && updatedAt ? <button type="button" className={s.textButton} aria-expanded={history} onClick={() => setHistory(!history)}>{history ? "이력 닫기" : "변경 이력"}</button> : null}
        {history ? <HistoryPanel setting={setting} onRollback={rolledBack} onUnauthorized={onUnauthorized} /> : null}
      </form>
      <Dialog open={confirm} onClose={() => setConfirm(false)} title="저장할까요?" actions={<><Button onClick={() => setConfirm(false)}>닫기</Button><Button variant="danger" onClick={save}>저장하기</Button></>}>
        {warning}
      </Dialog>
    </div>
  );
}
