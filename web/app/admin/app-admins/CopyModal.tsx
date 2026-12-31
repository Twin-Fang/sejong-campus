import { Button, Checkbox, Modal } from "@mantine/core";
import { useState } from "react";
import type { AppAdmin } from "@/lib/api";
import s from "../members/members.module.css";
import p from "./permissions.module.css";

type Props = { from: AppAdmin; others: AppAdmin[]; busy: boolean; onCopy: (targets: AppAdmin[]) => void; onClose: () => void };

/** 한 관리자의 권한을 받을 관리자를 고른다. 받는 쪽의 권한은 더하지 않고 똑같이 바꾼다 */
export function CopyModal({ from, others, busy, onCopy, onClose }: Props) {
  const [picked, setPicked] = useState<string[]>([]), all = picked.length === others.length;
  return (
    <Modal opened onClose={onClose} title={`${from.name} 님의 권한을 누구에게 복사할까요?`} size="lg" centered closeButtonProps={{ "aria-label": "닫기" }}>
      <span className={s.meta}>권한 {from.permissions.length}개를 똑같이 맞춰요. 받는 관리자가 원래 갖고 있던 권한은 남지 않아요.</span>
      <Checkbox my="md" label="모두 고르기" checked={all} indeterminate={!all && picked.length > 0} onChange={() => setPicked(all ? [] : others.map((it) => it.memberId))} />
      <Checkbox.Group value={picked} onChange={setPicked} aria-label="권한을 받을 관리자">
        <ul className={p.targets}>
          {others.map((it) => <li key={it.memberId}><Checkbox value={it.memberId} label={it.name} description={[it.studentId, it.permissions.length ? `지금 권한 ${it.permissions.length}개` : "아직 권한을 켜기 전이에요"].join(" · ")} /></li>)}
        </ul>
      </Checkbox.Group>
      <div className={p.foot}><Button variant="default" onClick={onClose}>닫기</Button><Button loading={busy} disabled={!picked.length} onClick={() => onCopy(others.filter((it) => picked.includes(it.memberId)))}>{picked.length ? `${picked.length}명에게 복사하기` : "복사하기"}</Button></div>
    </Modal>
  );
}
