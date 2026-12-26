"use client";

import { Button, Paper } from "@mantine/core";
import type { AdminAction } from "@/lib/api";
import { ActionTable } from "../actions/ActionTable";
import s from "../members/members.module.css";

/** 게임, 방, 음식을 관리한 최근 기록 */
export function Actions({ data, error, reload }: { data: AdminAction[] | null; error: string; reload: () => Promise<void> }) {
  return (
    <Paper withBorder component="section" className={s.panel}>
      <h2>관리 기록</h2>
      {error ? <div role="alert"><p>{error}</p><Button variant="default" onClick={() => void reload()}>다시 시도하기</Button></div>
        : !data ? <p role="status">불러오고 있어요</p> : data.length ? <ActionTable rows={data} /> : <p className={s.empty}>게임이나 음식을 바꾸면 누가 언제 했는지 남아요</p>}
    </Paper>
  );
}
