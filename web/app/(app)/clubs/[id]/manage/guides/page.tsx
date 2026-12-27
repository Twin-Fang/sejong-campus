"use client";

import { use, useCallback } from "react";
import { BackLink } from "@/components/BackLink";
import c from "@/components/community/community.module.css";
import { getClubGuides } from "@/lib/api";
import { ago } from "@/lib/community";
import s from "../../../clubs.module.css";
import { List } from "../../../List";
import { Row } from "../../../Rows";

/** 세종캠퍼스가 회장단에게 보낸 안내. 새로 회장단이 된 사람도 지난 안내를 본다 */
export default function GuidesPage({ params }: { params: Promise<{ id: string }> }) {
  const { id } = use(params), base = `/clubs/${id}/manage`;
  return (
    <div className={s.page}>
      <BackLink className={`${c.back} hit`} home={base} />
      <h1>세종캠퍼스 안내</h1>
      <p className={s.note}>회장과 부회장에게만 보여요.</p>
      <List load={useCallback((page: number) => getClubGuides(id, page), [id])} what="안내를" empty="세종캠퍼스가 안내를 보내면 여기에 보여요.">{(it) => <Row key={it.id} href={`${base}/guides/${it.id}`} title={it.title} about={ago(it.createdAt)} state={it.read ? undefined : "새 안내"} todo />}</List>
    </div>
  );
}
