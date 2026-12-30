import { useState } from "react";
import { Button } from "@/components/Button";
import { Dialog } from "@/components/Dialog";
import s from "./recruit.module.css";

type Props = { title: string; desc: string; /** 글 쓰는 칸의 이름. 없으면 묻기만 한다 */ field?: string; placeholder?: string; label: string; optional?: boolean; max: number; onClose: () => void; onSend: (text: string) => Promise<unknown> };

/** 한마디를 적어 보내는 확인 창. 열 때마다 새로 그린다 */
export function WriteDialog({ title, desc, field, placeholder, label, optional = false, max, onClose, onSend }: Props) {
  const [text, setText] = useState(""), [busy, setBusy] = useState(false);
  async function send() {
    setBusy(true);
    await onSend(text.trim());
    onClose();
  }
  return (
    <Dialog open onClose={onClose} title={title} actions={<><Button onClick={onClose}>닫기</Button><Button variant="danger" disabled={busy || (!optional && !text.trim())} onClick={() => void send()}>{label}</Button></>}>
      {desc}
      {field ? <label className={s.write}>{field}<textarea rows={3} maxLength={max} placeholder={placeholder} value={text} onChange={(e) => setText(e.target.value)} /></label> : null}
    </Dialog>
  );
}
