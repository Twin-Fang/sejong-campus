"use client";

import { Badge, Button, Modal, Table } from "@mantine/core";
import { useEffect, useState, type FormEvent } from "react";
import { Dialog } from "@/components/Dialog";
import { HISTORY_READY, putSetting, type Setting } from "@/lib/api";
import { toastError } from "@/lib/toast";
import { useFail } from "../useLoad";
import { formatTime } from "./formatTime";
import { HistoryPanel } from "./HistoryPanel";
import { PromptEditor } from "./PromptEditor";
import { SettingInput } from "./SettingInput";
import s from "./settings.module.css";

function StateBadge({ setting }: { setting: Setting }) {
  if (setting.updatedAt) return <Badge variant="light">{setting.type === "SECRET" ? "등록함" : "변경됨"}</Badge>;
  return <Badge variant="light" color="gray">{setting.configured ? "기본값 사용 중" : "서버 값 사용 중"}</Badge>;
}

/** 설정 한 줄. 고친 값(draft)은 저장하기 전까지 탭을 옮기거나 편집 창을 닫아도 남는다. */
export function SettingRow({ setting, blocked, onSaved }: { setting: Setting; /** 저장할 수 없으면 까닭 */ blocked: (key: string, next: string) => string; onSaved: (next: Setting, done: string) => void }) {
  const { key, type, label, description, value, min, max, warning, updatedAt, updatedBy } = setting;
  const initial = value ?? "";
  const fail = useFail();
  const [draft, setDraft] = useState(initial);
  const [busy, setBusy] = useState(false);
  const [confirm, setConfirm] = useState(false);
  const [open, setOpen] = useState(false); // 변경 이력 창, 긴 글이면 편집 창
  const dirty = draft !== initial;
  const reason = dirty ? blocked(key, draft) : "";
  const long = type === "LONG_TEXT";

  // ponytail: 새로 고침과 창 닫기만 막는다. 앱 안의 링크 이동까지 막아야 하면 그때 더한다
  useEffect(() => {
    if (!dirty) return;
    const warn = (e: BeforeUnloadEvent) => e.preventDefault();
    addEventListener("beforeunload", warn);
    return () => removeEventListener("beforeunload", warn);
  }, [dirty]);

  function done(next: Setting, message: string) {
    setDraft(next.value ?? "");
    onSaved(next, message);
  }
  async function save() {
    setConfirm(false);
    setBusy(true);
    try {
      done(await putSetting(key, draft), "저장했어요");
    } catch (err) {
      const message = fail(err, "지금은 저장하지 못했어요. 잠시 뒤 다시 시도해 주세요.");
      if (message) toastError(message);
    } finally {
      setBusy(false);
    }
  }
  function submit(e?: FormEvent) {
    e?.preventDefault();
    if (busy || !dirty || reason) return;
    if (warning) setConfirm(true);
    else void save();
  }

  const history = <HistoryPanel setting={setting} onRollback={(next) => done(next, "되돌렸어요")} />;
  const notes = (
    <>
      {type === "NUMBER" ? <p className={s.note}>{min}부터 {max}까지</p> : null}
      {reason ? <p className={s.bad} role="alert">{reason}</p> : dirty ? <p className={s.unsaved}>아직 저장 전이에요</p> : null}
    </>
  );
  return (
    <Table.Tr id={`setting-${key}`}>
      <Table.Td className={s.name}><strong>{label}</strong><p>{description}</p></Table.Td>
      <Table.Td>
        {long ? (
          <div className={s.control}>
            <p className={s.preview}>{draft}</p>
            <Button variant="default" onClick={() => setOpen(true)}>편집하기</Button>
          </div>
        ) : (
          <form noValidate className={s.control} onSubmit={submit}>
            <SettingInput setting={setting} value={draft} onChange={setDraft} />
            <Button type="submit" className={dirty ? undefined : s.saveHidden} disabled={!!reason} loading={busy}>저장</Button>
          </form>
        )}
        {long && open ? null : notes}
        <Dialog open={confirm} onClose={() => setConfirm(false)} title="저장할까요?" actions={<><Button variant="default" onClick={() => setConfirm(false)}>닫기</Button><Button onClick={() => void save()}>저장하기</Button></>}>
          {warning}
        </Dialog>
      </Table.Td>
      <Table.Td className={s.state}>
        <StateBadge setting={setting} />
        {updatedAt ? <p>{formatTime(updatedAt)}<br />{updatedBy} 님</p> : null}
        {HISTORY_READY && updatedAt && !long ? <Button variant="subtle" color="gray" size="compact-sm" onClick={() => setOpen(true)}>변경 이력</Button> : null}
        {long ? (
          <PromptEditor title={label} description={description} opened={open} onClose={() => setOpen(false)} value={draft} onChange={setDraft}
            dirty={dirty} busy={busy} onSave={() => submit()} notes={notes} history={updatedAt ? history : null} />
        ) : (
          <Modal opened={open} onClose={() => setOpen(false)} title={`${label} 변경 이력`} classNames={{ title: s.modalTitle }} size="lg">{history}</Modal>
        )}
      </Table.Td>
    </Table.Tr>
  );
}
