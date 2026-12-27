"use client";

import Link from "next/link";
import h from "@/app/(app)/home.module.css";
import { Icon } from "@/components/Icon";
import { Check } from "@/components/todo/Check";
import s from "@/components/todo/todo.module.css";
import { TODOS } from "@/lib/todo";
import { useToday, useTodoDay } from "@/lib/useTodoDay";

const FIRST = 4;

/** 오늘의 할 일: 약속과 내가 적은 것을 몇 개만 보인다. 과제 마감은 바로 아래 과목 마감에 있다. 받지 못하면 구역을 두지 않는다 */
export function TodayTodos() {
  const { value, toggle } = useTodoDay(useToday());
  if (!value) return null;
  const todos = value.categories.flatMap((category) => category.todos.map((todo) => ({ todo, tone: category.tone }))), shown = todos.slice(0, FIRST);
  return (
    <section className={h.sec} id="todos">
      <h2>오늘의 할 일<Link href={TODOS}>{todos.length > FIRST ? `${todos.length - FIRST}개 더 보기` : "할 일 보기"}</Link></h2>
      {todos.length || value.meets.length ? (
        <div className={s.group}>
          <ul>
            {value.meets.map(({ id, name, time }) => <li key={id}><Link href={`/meets/${id}`} className={s.dated}><Icon name="calendar" size={26} /><span><strong>{name}</strong><small>{time.startTime}~{time.endTime}</small></span></Link></li>)}
            {shown.map(({ todo, tone }) => <li key={todo.id} data-done={todo.done ? "" : undefined}><Check label={todo.content} done={todo.done} tone={tone} onToggle={() => toggle(todo)} /><Link href={TODOS} className={s.open}><strong>{todo.content}</strong></Link></li>)}
          </ul>
        </div>
      ) : <p className={h.none}>오늘은 뭐부터 할까요? 할 일을 적고 하나씩 체크해 보세요.</p>}
    </section>
  );
}
