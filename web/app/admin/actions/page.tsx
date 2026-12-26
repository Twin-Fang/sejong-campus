"use client";

import { getAdminActions } from "@/lib/api";
import { PagedList } from "../members/PagedList";
import { ActionTable } from "./ActionTable";

export default function ActionsPage() {
  return <PagedList load={getAdminActions} unit="건" empty="회원을 보거나 무언가를 바꾸면 여기에 남아요">{(rows) => <ActionTable rows={rows} />}</PagedList>;
}
