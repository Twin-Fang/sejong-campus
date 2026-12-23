"use client";

import { useSyncExternalStore } from "react";
import { currentToast, dismissToast, subscribeToast } from "@/lib/toast";
import s from "./ui.module.css";

/** 알림이 뜨는 자리. 화면 맨 바깥 틀에 한 번만 둔다. */
export function Toaster() {
  const item = useSyncExternalStore(subscribeToast, currentToast, () => null);
  return (
    <div className={s.toaster} role="status" aria-live="polite">
      {item ? (
        <div key={item.id} className={s.toast}>
          <span>{item.message}</span>
          {item.action ? (
            <button type="button" onClick={() => { item.action?.onClick(); dismissToast(item.id); }}>{item.action.label}</button>
          ) : null}
        </div>
      ) : null}
    </div>
  );
}
