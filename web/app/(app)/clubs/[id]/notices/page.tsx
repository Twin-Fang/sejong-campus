"use client";

import { use, useCallback } from "react";
import { clubApi } from "@/lib/api";
import { List } from "../../List";
import { ListPage } from "../../ListPage";
import { NoticeRow } from "../../Rows";

export default function NoticesPage({ params }: { params: Promise<{ id: string }> }) {
  const { id } = use(params), load = useCallback((page: number) => clubApi.getNotices(id, page), [id]);
  return (
    <ListPage clubId={id} title="공지" place="notices" create="공지 쓰기">
      <List load={load} what="공지를" empty="공지가 올라오면 여기에 보여요.">{(it) => <NoticeRow key={it.id} clubId={id} notice={it} />}</List>
    </ListPage>
  );
}
