"use client";

import { useState } from "react";
import { Chip } from "@/components/Chip";
import a from "../admin.module.css";
import { PROFILES, useOpenCount } from "../AdminNav";
import s from "../notices/review.module.css";
import { ProfileReportList } from "./ProfileReportList";

export default function ProfileReportsPage() {
  const [open, setOpen] = useState(true);
  const openCount = useOpenCount(PROFILES);
  return (
    <>
      <h1 className={a.title}>{openCount === null ? "프로필 신고" : openCount ? `확인할 프로필이 ${openCount}개 있어요` : "모두 확인했어요"}</h1>
      <div className={`${a.chips} ${s.tabs}`}>
        <Chip selected={open} onClick={() => setOpen(true)}>처리 전{openCount ? ` ${openCount}` : ""}</Chip>
        <Chip selected={!open} onClick={() => setOpen(false)}>처리함</Chip>
      </div>
      {/* 탭마다 새로 만들어 앞 탭의 늦은 응답이 섞이지 않는다 */}
      <ProfileReportList key={String(open)} open={open} />
    </>
  );
}
