"use client";

import { useState } from "react";
import { Button } from "@/components/Button";
import { Chip } from "@/components/Chip";
import { Sheet } from "@/components/community/Sheet";
import { TextField } from "@/components/TextField";
import { deleteTodo, putTodo, type Todo, type TodoCategory, type Weekday } from "@/lib/api";
import { md } from "@/lib/notice";
import { addDays, EVERY_DAY, firstDay, isDay, MAX_CONTENT, weekday, WEEKDAYS } from "@/lib/todo";
import { toast } from "@/lib/toast";
import { Dot } from "./Check";
import s from "./todo.module.css";

type Repeat = "ONCE" | "DAILY" | "WEEKLY";
const REPEATS: { value: Repeat; label: string }[] = [{ value: "ONCE", label: "한 번만" }, { value: "DAILY", label: "매일" }, { value: "WEEKLY", label: "요일마다" }];
const repeatOf = ({ repeatDays: { length } }: Todo): Repeat => (length === 0 ? "ONCE" : length === EVERY_DAY.length ? "DAILY" : "WEEKLY");

/** 고치면 언제부터 바뀌는지. 반복하지 않는 것은 따로 알리지 않는다 */
function changeNote(day: string, date: string, was: Repeat, repeat: Repeat): string {
  if (was === "ONCE") return repeat === "ONCE" ? "" : `${md(date)}부터 반복해요.`;
  if (repeat === "ONCE") return `${md(date)} 하루만 하고 반복을 멈춰요. ${md(day)} 전의 기록은 그대로예요.`;
  return date === day ? `${md(day)}부터 바뀌어요. 그 전의 기록은 그대로예요.` : `${md(date)}에 다시 시작하고 그 전까지 쉬어요. ${md(day)} 전의 기록은 그대로예요.`;
}

type Props = { todo: Todo; category: TodoCategory; categories: TodoCategory[]; day: string; today: string; run: (action: () => Promise<unknown>) => Promise<boolean>; onGo: (day: string) => void; onClose: () => void };

/** 할 일 하나: 내용, 날짜, 분류, 반복을 고치고, 미루거나 지운다 */
export function TodoSheet({ todo, category, categories, day, today, run, onGo, onClose }: Props) {
  const was = repeatOf(todo);
  const [content, setContent] = useState(todo.content), [date, setDate] = useState(day), [categoryId, setCategoryId] = useState(category.id), [repeat, setRepeat] = useState(was);
  const [days, setDays] = useState<Weekday[]>(was === "WEEKLY" ? todo.repeatDays : [weekday(day).value]), [deleting, setDeleting] = useState(false), [busy, setBusy] = useState(false);
  const isRight = Boolean(content.trim()) && isDay(date) && (was === "ONCE" || date >= day) && (repeat !== "WEEKLY" || days.length > 0);
  const repeatDays = repeat === "ONCE" ? [] : repeat === "DAILY" ? EVERY_DAY : days;
  const tone = categories.find((it) => it.id === categoryId)?.tone ?? category.tone;
  async function act(action: () => Promise<unknown>, done: () => void) {
    setBusy(true);
    if (await run(action)) { onClose(); done(); }
    else setBusy(false);
  }
  const save = (to: string) => act(() => putTodo(todo.id, day, { content: content.trim(), categoryId, date: to, repeatDays }), () => {
    const first = firstDay(to, repeatDays);
    if (first === day) toast("저장했어요");
    else toast(repeatDays.length ? `${md(first)}부터 보여요` : `${md(first)}로 옮겼어요`, "done", { label: "보러 가기", onClick: () => onGo(first) });
  });
  const remove = (scope: "DAY" | "FOLLOWING") => act(() => deleteTodo(todo.id, day, scope), () => toast("할 일을 지웠어요", "undone"));
  if (deleting) {
    return was === "ONCE" ? <Sheet key="delete" title="이 할 일을 지울까요?" desc={todo.content} onClose={onClose} action={<Button variant="danger" disabled={busy} onClick={() => void remove("DAY")}>지우기</Button>} /> : (
      <Sheet key="delete" title="어디까지 지울까요?" desc={todo.content} onClose={onClose}>
        <button type="button" disabled={busy} onClick={() => void remove("DAY")}><span>이 날만 지우기<small>{md(day)}에만 빠져요</small></span></button>
        <button type="button" disabled={busy} onClick={() => void remove("FOLLOWING")}><span>이 날부터 모두 지우기<small>{md(day)} 전의 기록은 그대로예요</small></span></button>
      </Sheet>
    );
  }
  const later = day < today ? { to: today, label: "오늘로 옮기기" } : { to: addDays(day, 1), label: day === today ? "내일로 미루기" : "다음 날로 미루기" };
  const note = isRight ? changeNote(day, date, was, repeat) : "";
  return (
    <Sheet key="edit" title="할 일 고치기" onClose={onClose} action={<Button variant="danger" disabled={busy || !isRight} onClick={() => void save(date)}>저장하기</Button>} form={(
      <div className={s.form}>
        <TextField label="할 일" maxLength={MAX_CONTENT} autoComplete="off" value={content} onChange={(e) => setContent(e.target.value)} />
        <label className={s.line}><span>{repeat === "ONCE" ? "날짜" : "시작하는 날"}</span><input type="date" required min={was === "ONCE" ? undefined : day} value={date} onChange={(e) => setDate(e.target.value)} /></label>
        <label className={s.line}><span>분류</span><Dot tone={tone} /><select aria-label="분류" value={categoryId} onChange={(e) => setCategoryId(e.target.value)}>{categories.map((it) => <option key={it.id} value={it.id}>{it.name}</option>)}</select></label>
        <div role="group" aria-labelledby="todo-repeat">
          <b id="todo-repeat">반복</b>
          <div className={s.chips}>{REPEATS.map((it) => <Chip key={it.value} selected={repeat === it.value} onClick={() => setRepeat(it.value)}>{it.label}</Chip>)}</div>
          {repeat === "WEEKLY" ? <div className={s.week} role="group" aria-label="요일">{WEEKDAYS.map(({ value, label }) => <Chip key={value} selected={days.includes(value)} aria-label={`${label}요일`} onClick={() => setDays(days.includes(value) ? days.filter((it) => it !== value) : [...days, value])}>{label}</Chip>)}</div> : null}
        </div>
        <p role="status">{repeat === "WEEKLY" && !days.length ? "반복할 요일을 골라 주세요." : note}</p>
        <div className={s.acts}>
          <Button disabled={busy} onClick={() => setDeleting(true)}>지우기</Button>
          {was === "ONCE" && repeat === "ONCE" && !todo.done ? <Button disabled={busy || !content.trim()} onClick={() => void save(later.to)}>{later.label}</Button> : null}
        </div>
      </div>
    )} />
  );
}
