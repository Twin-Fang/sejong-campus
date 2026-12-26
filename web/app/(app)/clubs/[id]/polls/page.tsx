"use client";

import { use, useCallback } from "react";
import { clubApi } from "@/lib/api";
import { List } from "../../List";
import { ListPage } from "../../ListPage";
import { PollRow } from "../../Rows";

export default function PollsPage({ params }: { params: Promise<{ id: string }> }) {
  const { id } = use(params), load = useCallback((page: number) => clubApi.getPolls(id, page), [id]);
  return (
    <ListPage clubId={id} title="투표" place="polls" create="투표 만들기">
      <List load={load} what="투표를" empty="투표가 시작되면 여기에 보여요.">{(it) => <PollRow key={it.id} clubId={id} poll={it} />}</List>
    </ListPage>
  );
}
