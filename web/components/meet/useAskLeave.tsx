"use client";

import { useEffect, useState } from "react";
import { Button } from "@/components/Button";
import { Dialog } from "@/components/Dialog";

/** 저장하지 않은 것이 있을 때 나가기 전에 묻는다. ask로 감싼 이동만 묻고, 창을 닫거나 새로 고칠 때는 브라우저가 묻는다 */
export function useAskLeave(dirty: boolean, title: string, desc: string) {
  const [going, setGoing] = useState<{ go: () => void } | null>(null);
  useEffect(() => {
    if (!dirty) return;
    const warn = (e: BeforeUnloadEvent) => e.preventDefault();
    addEventListener("beforeunload", warn);
    return () => removeEventListener("beforeunload", warn);
  }, [dirty]);
  const close = () => setGoing(null);
  return {
    ask: (go: () => void) => (dirty ? setGoing({ go }) : go()),
    dialog: <Dialog open={going !== null} onClose={close} title={title} actions={<><Button onClick={close}>닫기</Button><Button variant="danger" onClick={() => { close(); going?.go(); }}>나가기</Button></>}>{desc}</Dialog>,
  };
}
