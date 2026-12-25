"use client";

import { ActionIcon, Button, Switch, Table } from "@mantine/core";
import { useState } from "react";
import { Dialog } from "@/components/Dialog";
import { Icon } from "@/components/Icon";
import { deleteBoard, getAdminBoards, putBoardHidden, putBoardOrder, type AdminBoard } from "@/lib/api";
import { SPACES, topicOf } from "@/lib/community";
import { toast, toastError } from "@/lib/toast";
import { useFail, useLoad } from "../useLoad";
import { BoardForm } from "./BoardForm";
import s from "./community.module.css";

export default function BoardsPage() {
  const { data: boards, error, reload } = useLoad(getAdminBoards);
  const fail = useFail();
  const [busy, setBusy] = useState(false);
  const [editing, setEditing] = useState<AdminBoard | "new" | null>(null);
  const [deleting, setDeleting] = useState<AdminBoard | null>(null);

  async function run(work: () => Promise<unknown>, done: string) {
    setBusy(true);
    try {
      await work();
      toast(done);
    } catch (err) {
      const message = fail(err, "지금은 저장하지 못했어요. 잠시 뒤 다시 시도해 주세요.");
      if (message) toastError(message);
    }
    await reload();
    setBusy(false);
  }
  function move(index: number, step: 1 | -1) {
    const ids = boards!.map((b) => b.id);
    [ids[index], ids[index + step]] = [ids[index + step], ids[index]];
    void run(() => putBoardOrder(ids), "순서를 바꿨어요");
  }

  return (
    <>
      <div className={s.top}>
        <p className={s.lead}>학생에게 이 순서대로 보여요. 숨긴 게시판은 안에 있는 글까지 보이지 않아요.</p>
        <Button onClick={() => setEditing("new")}>게시판 추가하기</Button>
      </div>
      {error ? (
        <div role="alert"><p>{error}</p><Button variant="default" onClick={() => void reload()}>다시 시도하기</Button></div>
      ) : !boards ? (
        <p role="status">불러오고 있어요</p>
      ) : !boards.length ? (
        <p>게시판을 추가하면 여기에 모여요</p>
      ) : (
        <Table className={`${s.table} ${s.boards}`} verticalSpacing="sm" horizontalSpacing="lg" withTableBorder>
          <Table.Thead><Table.Tr><Table.Th>순서</Table.Th><Table.Th>게시판</Table.Th><Table.Th>글 수</Table.Th><Table.Th>학생에게</Table.Th><Table.Th>관리</Table.Th></Table.Tr></Table.Thead>
          <Table.Tbody>
            {boards.map((board, i) => (
              <Table.Tr key={board.id}>
                <Table.Td>
                  <div className={s.acts}>
                    <ActionIcon variant="default" size="lg" className={s.up} aria-label={`${board.name} 위로 옮기기`} disabled={busy || i === 0} onClick={() => move(i, -1)}><Icon name="down" size={18} /></ActionIcon>
                    <ActionIcon variant="default" size="lg" aria-label={`${board.name} 아래로 옮기기`} disabled={busy || i === boards.length - 1} onClick={() => move(i, 1)}><Icon name="down" size={18} /></ActionIcon>
                  </div>
                </Table.Td>
                <Table.Td><strong className={s.name}>{board.name}</strong><p className={s.meta}>{SPACES.find((it) => it.value === board.space)?.label ?? "공간 없음"}{board.space ? ` · ${topicOf(board)}` : ""}</p><p className={s.meta}>{board.description}</p></Table.Td>
                <Table.Td>글 {board.postCount.toLocaleString()}개</Table.Td>
                <Table.Td>
                  <Switch aria-label={`${board.name} 학생에게 보이기`} label={board.hidden ? "숨겼어요" : "보여요"} checked={!board.hidden} disabled={busy}
                    onChange={() => void run(() => putBoardHidden(board.id, !board.hidden), board.hidden ? "다시 보여요" : "숨겼어요")} />
                </Table.Td>
                <Table.Td>
                  <div className={s.acts}>
                    <Button variant="default" size="compact-md" disabled={busy} onClick={() => setEditing(board)}>고치기</Button>
                    {board.postCount ? null : <Button variant="default" size="compact-md" disabled={busy} onClick={() => setDeleting(board)}>지우기</Button>}
                  </div>
                </Table.Td>
              </Table.Tr>
            ))}
          </Table.Tbody>
        </Table>
      )}
      {editing ? <BoardForm board={editing === "new" ? null : editing} onClose={() => setEditing(null)} onSaved={() => { setEditing(null); void reload(); }} /> : null}
      <Dialog open={!!deleting} onClose={() => setDeleting(null)} title={`${deleting?.name ?? ""} 게시판을 지울까요?`}
        actions={<><Button variant="default" onClick={() => setDeleting(null)}>닫기</Button><Button onClick={() => { setDeleting(null); void run(() => deleteBoard(deleting!.id), "지웠어요"); }}>지우기</Button></>}>
        잠시 감추려면 지우는 대신 숨길 수 있어요.
      </Dialog>
    </>
  );
}
