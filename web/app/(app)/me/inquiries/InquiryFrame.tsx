import type { ReactNode } from "react";
import s from "@/components/me/me.module.css";
import { SideMenu } from "@/components/me/MeMenu";
import m from "@/components/me/menu.module.css";
import { meGroups } from "@/components/me/views";

export const GROUPS = meGroups("/me");

/** 문의 화면의 틀. 넓은 화면은 왼쪽에 내 정보 메뉴가 그대로 있다 */
export function InquiryFrame({ current, children }: { current: "ask" | "inquiries"; children: ReactNode }) {
  return (
    <div className={m.frame}>
      <SideMenu groups={GROUPS} current={current} />
      <div className={s.detail}>{children}</div>
    </div>
  );
}
