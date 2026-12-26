import { Button, Modal } from "@mantine/core";
import { useState } from "react";
import { toast, toastError } from "@/lib/toast";
import s from "../members/members.module.css";
import { useFail } from "../useLoad";

type Ask = { title: string; desc: string; label: string; /** 하기 전에 한 번 더 물을 것 */ next?: Ask; run?: () => Promise<unknown> };

/** 동아리를 바꾸는 일을 하고 결과를 알린다. 되돌리기 어려운 일은 ask로 한 번 더 묻는다 */
export function useAct() {
  const fail = useFail(), [busy, setBusy] = useState(false), [asked, setAsked] = useState<Ask | null>(null), [open, setOpen] = useState(false);
  async function act(action: () => Promise<unknown>, done?: string) {
    setBusy(true);
    try {
      await action();
      if (done) toast(done);
      return true;
    } catch (err) {
      const message = fail(err, "지금은 처리하지 못했어요. 잠시 뒤 다시 시도해 주세요.");
      if (message) toastError(message);
      return false;
    } finally {
      setBusy(false);
    }
  }
  async function go() {
    if (asked?.next) return setAsked(asked.next);
    await asked?.run?.();
    setOpen(false);
  }
  const dialog = (
    <Modal opened={open} onClose={() => setOpen(false)} title={asked?.title} centered closeButtonProps={{ "aria-label": "닫기" }}>
      <p>{asked?.desc}</p>
      <div className={s.confirm} style={{ marginTop: 16 }}><Button variant="default" onClick={() => setOpen(false)}>닫기</Button><Button loading={busy} onClick={() => void go()}>{asked?.label}</Button></div>
    </Modal>
  );
  return { busy, act, ask: (next: Ask) => { setAsked(next); setOpen(true); }, dialog };
}
