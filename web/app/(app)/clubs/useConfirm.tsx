import { useState } from "react";
import { Button } from "@/components/Button";
import { Dialog } from "@/components/Dialog";

type Ask = { title: string; desc: string; label: string; /** 하기 전에 한 번 더 물을 것 */ next?: Ask; run?: () => Promise<unknown> };

/** 되돌리기 어려운 일을 하기 전에 한 번 더 묻는다. 끝나면 창을 닫는다 */
export function useConfirm() {
  const [asked, setAsked] = useState<Ask | null>(null), [open, setOpen] = useState(false), [busy, setBusy] = useState(false);
  const close = () => setOpen(false);
  async function go() {
    if (asked?.next) return setAsked(asked.next);
    setBusy(true);
    await asked?.run?.();
    setBusy(false);
    close();
  }
  return {
    ask: (next: Ask) => { setAsked(next); setOpen(true); },
    dialog: <Dialog open={open} onClose={close} title={asked?.title ?? ""} actions={<><Button onClick={close}>닫기</Button><Button variant="danger" disabled={busy} onClick={() => void go()}>{asked?.label}</Button></>}>{asked?.desc}</Dialog>,
  };
}
