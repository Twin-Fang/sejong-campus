"use client";

import { useSyncExternalStore } from "react";
import { currentToast, dismissToast, subscribeToast } from "@/lib/toast";
import s from "./ui.module.css";

const CHECK = "M7 12.5 10.4 15.9 17 9";
const MARK = { done: CHECK, undone: CHECK, error: "M12 6.8v6M12 16.8v.1" };

/** 알림이 뜨는 자리. 화면 맨 바깥 틀에 한 번만 둔다. 모양은 앱의 알림(notice_toast.dart)과 같다. */
export function Toaster() {
  const item = useSyncExternalStore(subscribeToast, currentToast, () => null);
  return (
    <div className={s.toaster} data-below-header={item?.belowHeader || undefined} role="status" aria-live="polite">
      {item ? (
        <div key={item.id} className={s.toast} data-kind={item.kind}>
          <svg viewBox="0 0 24 24" aria-hidden="true"><circle cx="12" cy="12" r="11" /><path pathLength={1} d={MARK[item.kind]} /></svg>
          <span>{item.message}</span>
          {item.action ? (
            <button type="button" onClick={() => { item.action?.onClick(); dismissToast(item.id); }}>{item.action.label}</button>
          ) : null}
        </div>
      ) : null}
    </div>
  );
}
