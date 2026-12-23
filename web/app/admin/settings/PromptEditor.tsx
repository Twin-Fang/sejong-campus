import { Button, Modal, Textarea } from "@mantine/core";
import type { ReactNode } from "react";
import s from "./settings.module.css";

/** 긴 글 편집 창. 왼쪽에서 고치고 오른쪽에서 예전 값을 견주어 본다. */
export function PromptEditor({ title, description, opened, onClose, value, onChange, dirty, busy, onSave, notes, history }: {
  title: string; description: string; opened: boolean; onClose: () => void; value: string; onChange: (next: string) => void;
  dirty: boolean; busy: boolean; onSave: () => void; notes: ReactNode; history: ReactNode;
}) {
  return (
    <Modal opened={opened} onClose={onClose} title={title} classNames={{ title: s.modalTitle }} size={1200}>
      <div className={s.editor}>
        <div>
          <Textarea aria-label={title} description={description} value={value} onChange={(e) => onChange(e.currentTarget.value)} autosize minRows={14} maxRows={22} data-autofocus />
          <div className={s.editorFoot}>
            <div>{notes}<p className={s.note}>{value.length.toLocaleString("ko-KR")}자</p></div>
            <Button disabled={!dirty} loading={busy} onClick={onSave}>저장</Button>
          </div>
        </div>
        <section>
          <h3>변경 이력</h3>
          {history ?? <p className={s.note}>값을 바꾸면 예전 값이 여기에 남아요</p>}
        </section>
      </div>
    </Modal>
  );
}
