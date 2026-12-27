"use client";

import Link from "next/link";
import type { ReactNode } from "react";
import { BackLink } from "@/components/BackLink";
import c from "@/components/community/community.module.css";
import ui from "@/components/ui.module.css";
import { getMyClubs } from "@/lib/api";
import { useLoad } from "@/lib/useLoad";
import s from "./clubs.module.css";

/** 공지, 행사, 투표 목록 화면의 틀. 새로 만드는 버튼은 운영진에게만 보인다 */
export function ListPage({ clubId, title, place, create, children }: { clubId: string; title: string; place: "notices" | "events" | "polls"; create: string; children: ReactNode }) {
  const managed = useLoad(getMyClubs).value?.managed.some((it) => it.clubId === clubId);
  return (
    <div className={s.page}>
      <BackLink className={`${c.back} hit`} home={`/clubs/${clubId}`} />
      <h1>{title}</h1>
      {managed ? <div className={s.acts}><Link href={`/clubs/${clubId}/${place}/new`} className={ui.btn}>{create}</Link></div> : null}
      {children}
    </div>
  );
}
