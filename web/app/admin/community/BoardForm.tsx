"use client";

import { Button, Modal, TextInput } from "@mantine/core";
import { useState, type FormEvent } from "react";
import { createBoard, putBoard, type AdminBoard } from "@/lib/api";
import { toast } from "@/lib/toast";
import { useFail } from "../useLoad";
import s from "./community.module.css";

/** 게시판을 추가하거나 고치는 창. board가 null이면 추가한다. */
export function BoardForm({ board, onClose, onSaved }: { board: AdminBoard | null; onClose: () => void; onSaved: () => void }) {
  const fail = useFail();
  const [name, setName] = useState(board?.name ?? "");
  const [description, setDescription] = useState(board?.description ?? "");
  const [error, setError] = useState("");
  const [busy, setBusy] = useState(false);

  async function submit(e: FormEvent) {
    e.preventDefault();
    setBusy(true);
    try {
      if (board) await putBoard(board.id, { name, description });
      else await createBoard({ name, description });
      toast(board ? "저장했어요" : "추가했어요");
      onSaved();
    } catch (err) {
      setError(fail(err, "지금은 저장하지 못했어요. 잠시 뒤 다시 시도해 주세요."));
      setBusy(false);
    }
  }

  return (
    <Modal opened onClose={onClose} title={board ? "게시판 고치기" : "게시판 추가하기"} closeButtonProps={{ "aria-label": "닫기" }}>
      <form noValidate className={s.form} onSubmit={submit}>
        <TextInput data-autofocus label="이름" maxLength={20} value={name} onChange={(e) => setName(e.target.value)} />
        <TextInput label="설명" description="게시판 이름 아래에 보여요" maxLength={100} value={description} onChange={(e) => setDescription(e.target.value)} />
        {error ? <p className={s.bad} role="alert">{error}</p> : null}
        <Button type="submit" loading={busy} disabled={!name.trim()}>{board ? "저장하기" : "추가하기"}</Button>
      </form>
    </Modal>
  );
}
