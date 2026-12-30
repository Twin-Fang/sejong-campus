"use client";

import { Badge, Button } from "@mantine/core";
import { useState } from "react";
import { liftSuspension, type Suspension } from "@/lib/api";
import { toast, toastError } from "@/lib/toast";
import { useAdmin } from "../adminMe";
import { useFail } from "../useLoad";
import { fullTime, SCOPE } from "./format";
import s from "./members.module.css";

/** 정지 목록. 회원 상세에서는 풀렸거나 끝난 이전 제재도 함께 보인다. */
export function SuspensionList({ items, onLifted }: { items: Suspension[]; onLifted: () => void }) {
  const fail = useFail(), { can } = useAdmin();
  const [busy, setBusy] = useState(false);

  async function lift(id: number) {
    setBusy(true);
    try {
      await liftSuspension(id);
      toast("정지를 풀었어요");
      onLifted();
    } catch (err) {
      const message = fail(err, "지금은 정지를 풀지 못했어요. 잠시 뒤 다시 시도해 주세요.");
      if (message) toastError(message);
    } finally {
      setBusy(false);
    }
  }

  return (
    <ul className={s.list}>
      {items.map((x) => (
        <li key={x.id} className={s.row}>
          <div>
            <strong>{x.studentId} · {x.reason}</strong>
            <div className={s.meta}>
              <Badge size="md" variant="light" color={x.active ? "crimson" : "gray"}>{SCOPE[x.scope]}</Badge>{" "}
              {fullTime(x.createdAt)}부터 {x.endsAt ? `${fullTime(x.endsAt)}까지` : "영구"} · {x.suspendedBy} 님이 정지했어요
              {x.liftedAt ? ` · ${fullTime(x.liftedAt)}에 ${x.liftedBy} 님이 풀었어요` : x.active ? "" : " · 기간이 끝났어요"}
            </div>
          </div>
          {x.active && can("MEMBER_SUSPEND") ? <Button variant="default" disabled={busy} onClick={() => void lift(x.id)}>정지 풀기</Button> : null}
        </li>
      ))}
    </ul>
  );
}
