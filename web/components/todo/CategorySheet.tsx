"use client";

import { useState } from "react";
import { Button } from "@/components/Button";
import { Sheet } from "@/components/community/Sheet";
import { Icon } from "@/components/Icon";
import { TextField } from "@/components/TextField";
import { createTodoCategory, deleteTodoCategory, putTodoCategory, type TodoCategory } from "@/lib/api";
import { attempt } from "@/lib/community";
import { toast } from "@/lib/toast";
import s from "./todo.module.css";

/** 색 번호는 앱과 같다 */
const TONES = ["빨강", "파랑", "초록", "노랑", "보라"];
const MAX_NAME = 20;

/** 분류 하나를 더하거나 이름과 색을 고치고 지운다. category가 없으면 더한다 */
export function CategorySheet({ category, count, onSaved, onClose }: { category?: TodoCategory; /** 지금 있는 분류의 수 */ count: number; onSaved: () => void; onClose: () => void }) {
  const [name, setName] = useState(category?.name ?? ""), [tone, setTone] = useState(category?.tone ?? count % TONES.length), [deleting, setDeleting] = useState(false), [busy, setBusy] = useState(false);
  async function act(action: () => Promise<unknown>, done: string, kind?: "undone") {
    setBusy(true);
    if (await attempt(action)) { toast(done, kind); onSaved(); onClose(); }
    else setBusy(false);
  }
  function save() {
    const body = { name: name.trim(), tone, friendsVisible: category?.friendsVisible ?? false };
    return category ? act(() => putTodoCategory(category.id, body), "저장했어요") : act(() => createTodoCategory(body), "분류를 더했어요");
  }
  if (category && deleting) {
    return <Sheet key="delete" title="이 분류를 지울까요?" desc={`${category.name}에 적은 할 일과 지난 기록도 함께 지우고 되돌릴 수 없어요.`} onClose={onClose}
      action={<Button variant="danger" disabled={busy} onClick={() => void act(() => deleteTodoCategory(category.id), "분류를 지웠어요", "undone")}>지우기</Button>} />;
  }
  return (
    <Sheet key="edit" title={category ? "분류 고치기" : "분류 더하기"} onClose={onClose} action={<Button variant="danger" disabled={busy || !name.trim()} onClick={() => void save()}>{category ? "저장하기" : "더하기"}</Button>} form={(
      <div className={s.form}>
        <TextField label="이름" placeholder="전공 공부" maxLength={MAX_NAME} autoComplete="off" value={name} onChange={(e) => setName(e.target.value)} />
        <div role="radiogroup" aria-labelledby="category-tone">
          <b id="category-tone">색</b>
          <div className={s.tones}>{TONES.map((label, i) => <label key={label}><input type="radio" name="tone" aria-label={label} checked={tone === i} onChange={() => setTone(i)} /><i data-tone={i}>{tone === i ? <Icon name="check" size={18} /> : null}</i></label>)}</div>
        </div>
        {/* 마지막 하나는 지울 수 없다 */}
        {category && count > 1 ? <div className={s.acts}><Button disabled={busy} onClick={() => setDeleting(true)}>분류 지우기</Button></div> : null}
      </div>
    )} />
  );
}
