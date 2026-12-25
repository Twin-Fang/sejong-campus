"use client";

import { useSyncExternalStore } from "react";
import chat from "@/components/chat/chat.module.css";
import f from "@/components/friend/friend.module.css";
import { sendsUsage, setSendsUsage, subscribeUsage } from "@/lib/analytics";

/** 이용 통계(GA4)를 보낼지. 이 브라우저에만 남아서 로그인하지 않아도 바꿀 수 있다 */
export function UsageStatsSwitch() {
  const on = useSyncExternalStore(subscribeUsage, sendsUsage, () => true);
  return (
    <button type="button" className={f.setting} role="switch" aria-checked={on} onClick={() => setSendsUsage(!on)}>
      <span>이용 통계 보내기<small>어떤 화면을 많이 쓰는지 알아보고 서비스를 고쳐요. 이름과 학번은 보내지 않아요.</small></span><i className={chat.switch} aria-hidden="true" />
    </button>
  );
}
