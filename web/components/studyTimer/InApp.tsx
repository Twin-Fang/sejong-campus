"use client";

import { useSyncExternalStore } from "react";
import { Icon } from "@/components/Icon";
import { openInApp } from "@/lib/share";
import { STUDY_TIMER } from "@/lib/studyTimer";
import { toast } from "@/lib/toast";
import s from "./studyTimer.module.css";

const subscribe = () => () => {};

/** 타이머는 앱에서만 켠다. 휴대폰이면 앱의 타이머를 여는 버튼도 보인다 */
export function InApp() {
  const phone = useSyncExternalStore(subscribe, () => /android|iphone|ipad|ipod/i.test(navigator.userAgent), () => false);
  return (
    <div className={s.inApp}>
      <p className={s.sub}>타이머는 세종캠퍼스 앱에서 켤 수 있어요.</p>
      {phone ? <button type="button" className={s.link} onClick={() => { if (!openInApp(STUDY_TIMER)) toast("메뉴에서 ‘외부 브라우저에서 열기’를 누르면 앱으로 갈 수 있어요."); }}>앱에서 열기<Icon name="next" size={16} /></button> : null}
    </div>
  );
}
