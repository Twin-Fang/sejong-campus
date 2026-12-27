"use client";

import Link from "next/link";
import { useRef, useState, type KeyboardEvent } from "react";
import { flushSync } from "react-dom";
import { TaskSheet } from "@/components/course/Tasks";
import { Icon } from "@/components/Icon";
import type { EcampusTask, Todo, TodoCategory, TodoDay, TodoMeet } from "@/lib/api";
import { dueTime } from "@/lib/ecampus";
import { useKept } from "@/lib/kept";
import { MAX_CONTENT, repeatLabel } from "@/lib/todo";
import { Box, Check, Dot } from "./Check";
import s from "./todo.module.css";

const DEADLINE_TONE = 0;

/** "데이터구조 · 오늘 23:59까지 · 제출하면 체크해 드려요" */
function TaskAbout({ task: { courseName, kind, done, endsAt } }: { task: EcampusTask }) {
  if (done) return <small>{courseName} · {kind === "VIDEO" ? "다 봤어요" : "냈어요"}</small>;
  const due = endsAt && dueTime(endsAt);
  return <small>{courseName} · {due ? <><b data-hot={due.isPast ? undefined : ""}>{due.label}</b> · </> : null}{done === null ? "집현캠퍼스에서 확인해 주세요" : kind === "VIDEO" ? "다 보면 체크해 드려요" : "제출하면 체크해 드려요"}</small>;
}

/** 집현캠퍼스 마감과 정한 약속. 마감은 직접 체크하지 못하고 제출 상태를 따른다 */
function Dated({ tasks, meets }: { tasks: EcampusTask[]; meets: TodoMeet[] }) {
  const [picked, setPicked] = useState<EcampusTask | null>(null);
  if (!tasks.length && !meets.length) return null;
  return (
    <section className={s.group}>
      <h3><Dot tone={DEADLINE_TONE} />과제와 약속</h3>
      <ul>
        {tasks.map((it) => (
          <li key={it.id} data-done={it.done ? "" : undefined}><button type="button" className={s.dated} onClick={() => setPicked(it)}><Box done={it.done === true} tone={DEADLINE_TONE} /><span><strong>{it.title}</strong><TaskAbout task={it} /></span></button></li>
        ))}
        {meets.map(({ id, name, time }) => (
          <li key={id}><Link href={`/meets/${id}`} className={s.dated}><Icon name="calendar" size={26} /><span><strong>{name}</strong><small>{time.startTime}~{time.endTime}</small></span></Link></li>
        ))}
      </ul>
      {picked ? <TaskSheet tasks={[picked]} onClose={() => setPicked(null)} /> : null}
    </section>
  );
}

type Draft = { categoryId: string; text: string };
type Props = { value: TodoDay; onToggle: (todo: Todo) => void; onOpen: (todo: Todo, category: TodoCategory) => void; /** 저장했는지를 돌려준다 */ onAdd: (categoryId: string, content: string) => Promise<boolean> };

/** 고른 날의 할 일. 분류 옆 더하기를 누르면 한 줄을 적고, Enter를 누르면 이어서 적는다 */
export function TodoList({ value: { categories, deadlines, meets }, onToggle, onOpen, onAdd }: Props) {
  const [draft, setDraft] = useKept<Draft | null>("todo", null), input = useRef<HTMLInputElement>(null);
  const isEmpty = !deadlines.tasks.length && !meets.length && categories.every((it) => !it.todos.length);
  // 비어 있는 날은 바로 적을 수 있게 첫 칸을 열어 둔다
  const adding = draft ?? (isEmpty && categories.length ? { categoryId: categories[0].id, text: "" } : null);
  async function add({ categoryId, text }: Draft, next: Draft | null) {
    const content = text.trim();
    setDraft(next);
    // 저장하지 못했으면 적은 글을 돌려준다. 그새 다른 것을 적었으면 그대로 둔다
    if (content && !await onAdd(categoryId, content)) setDraft((now) => (now?.text ? now : { categoryId, text }));
  }
  function open(categoryId: string) {
    const next = { categoryId, text: "" };
    // 그 자리에서 바로 포커스를 옮겨야 휴대폰 자판이 뜬다
    flushSync(() => { if (adding?.text.trim()) void add(adding, next); else setDraft(next); });
    input.current?.focus();
  }
  function onKeyDown(e: KeyboardEvent, now: Draft) {
    // 한글을 조합하는 중의 Enter는 글자를 끝내는 것이다. 사파리는 조합이 끝난 뒤에 229로 알린다
    if (e.nativeEvent.isComposing || e.keyCode === 229) return;
    if (e.key === "Enter") { e.preventDefault(); void add(now, { categoryId: now.categoryId, text: "" }); }
    if (e.key === "Escape") setDraft(null);
  }
  return (
    <>
      <Dated tasks={deadlines.tasks} meets={meets} />
      {categories.map((category) => (
        <section key={category.id} className={s.group}>
          <h3><Dot tone={category.tone} /><span>{category.name}</span><i role="img" aria-label={category.friendsVisible ? ", 친구가 볼 수 있어요" : ", 나만 봐요"}><Icon name={category.friendsVisible ? "people" : "lock"} size={16} /></i>
            <button type="button" className={s.icon} aria-label={`${category.name}에 할 일 더하기`} onClick={() => open(category.id)}><Icon name="plus" size={22} /></button>
          </h3>
          <ul>
            {category.todos.map((todo) => {
              const about = [repeatLabel(todo.repeatDays), todo.cheerCount && `친구 ${todo.cheerCount}명이 응원했어요`].filter(Boolean).join(" · ");
              return (
                <li key={todo.id} data-done={todo.done ? "" : undefined}>
                  <Check label={todo.content} done={todo.done} tone={category.tone} onToggle={() => onToggle(todo)} />
                  <button type="button" className={s.open} aria-label={`${todo.content} 고치기`} onClick={() => onOpen(todo, category)}><strong>{todo.content}</strong>{about ? <small>{about}</small> : null}</button>
                </li>
              );
            })}
            {adding?.categoryId === category.id ? (
              <li className={s.adding}><Box done={false} tone={category.tone} />
                <input ref={input} aria-label={`${category.name}에 더할 할 일`} placeholder="할 일을 적어 보세요" maxLength={MAX_CONTENT} enterKeyHint="done" autoComplete="off" value={adding.text}
                  onChange={(e) => setDraft({ categoryId: category.id, text: e.target.value })} onKeyDown={(e) => onKeyDown(e, adding)} onBlur={() => void add(adding, null)} />
              </li>
            ) : null}
          </ul>
        </section>
      ))}
    </>
  );
}
