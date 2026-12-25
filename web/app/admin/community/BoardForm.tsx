"use client";

import { Button, Modal, Select, TextInput } from "@mantine/core";
import { useState, type FormEvent } from "react";
import { createBoard, putBoard, type AdminBoard } from "@/lib/api";
import { SPACES } from "@/lib/community";
import { toast, toastError } from "@/lib/toast";
import { useFail } from "../useLoad";
import s from "./community.module.css";

/** 게시판을 추가하거나 고치는 창. board가 null이면 추가한다. */
export function BoardForm({ board, onClose, onSaved }: { board: AdminBoard | null; onClose: () => void; onSaved: () => void }) {
  const fail = useFail();
  const [name, setName] = useState(board?.name ?? "");
  const [description, setDescription] = useState(board?.description ?? "");
  const [space, setSpace] = useState(board?.space ?? null), [topic, setTopic] = useState(board?.topic ?? "");
  const [busy, setBusy] = useState(false);

  async function submit(e: FormEvent) {
    e.preventDefault();
    setBusy(true);
    const body = { name, description, space, topic: (space && topic.trim()) || null };
    try {
      if (board) await putBoard(board.id, body);
      else await createBoard(body);
      toast(board ? "저장했어요" : "추가했어요");
      onSaved();
    } catch (err) {
      const message = fail(err, "지금은 저장하지 못했어요. 잠시 뒤 다시 시도해 주세요.");
      if (message) toastError(message);
      setBusy(false);
    }
  }

  return (
    <Modal opened onClose={onClose} title={board ? "게시판 고치기" : "게시판 추가하기"} closeButtonProps={{ "aria-label": "닫기" }}>
      <form noValidate className={s.form} onSubmit={submit}>
        <TextInput data-autofocus label="이름" maxLength={20} value={name} onChange={(e) => setName(e.target.value)} />
        <TextInput label="설명" description="게시판 이름 아래에 보여요" maxLength={100} value={description} onChange={(e) => setDescription(e.target.value)} />
        <Select label="공간" placeholder="정하지 않음" data={SPACES} value={space} onChange={setSpace} allowDeselect={false} clearable={!board?.space}
          description={space === "FRESHMAN" ? "올해 입학한 학번만 글을 쓸 수 있어요" : board?.space ? "다른 공간으로 옮길 수 있지만 비울 수는 없어요" : "정하지 않으면 글이 '전체'에서만 보여요"} />
        {space ? <TextInput label="주제" description={`공간 안에서 보일 짧은 이름이에요. 비우면 ${board?.topic ? "지금 주제가 남아요" : "게시판 이름을 써요"}`} maxLength={20} value={topic} onChange={(e) => setTopic(e.target.value)} /> : null}
        <Button type="submit" loading={busy} disabled={!name.trim()}>{board ? "저장하기" : "추가하기"}</Button>
      </form>
    </Modal>
  );
}
