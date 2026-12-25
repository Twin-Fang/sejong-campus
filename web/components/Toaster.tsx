"use client";

import { useEffect, useRef, useSyncExternalStore } from "react";
import { currentToast, dismissToast, subscribeToast } from "@/lib/toast";
import { Icon } from "./Icon";
import { Logo } from "./Logo";
import s from "./ui.module.css";

const CHECK = "M7 12.5 10.4 15.9 17 9";
const MARK = { done: CHECK, undone: CHECK, error: "M12 6.8v6M12 16.8v.1" };

/** 알림이 뜨는 자리. 화면 맨 바깥 틀에 한 번만 둔다. 모양은 앱의 알림(notice_toast.dart)과 같다. */
export function Toaster() {
  const item = useSyncExternalStore(subscribeToast, currentToast, () => null);
  const ref = useRef<HTMLDivElement>(null), id = item?.id;
  // 열려 있는 창(dialog)보다 위에 보이게 띄울 때마다 맨 위 층에 다시 올린다. popover가 없는 브라우저에서는 창 뒤에 보인다
  useEffect(() => {
    const el = ref.current;
    if (!id || !el?.showPopover) return;
    el.showPopover();
    return () => el.hidePopover();
  }, [id]);
  const move = item?.move;
  return (
    <div ref={ref} popover="manual" className={s.toaster} data-move={move && (move.isReturn ? "return" : "enter")} role="status" aria-live="polite">
      {item && move ? (
        <div key={item.id} className={s.movePill}>
          {move.icon ? <Icon name={move.icon} size={18} /> : <Logo size={18} />}
          <span><b>{move.name}</b>{item.message.slice(move.name.length)}</span>
        </div>
      ) : item ? (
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
