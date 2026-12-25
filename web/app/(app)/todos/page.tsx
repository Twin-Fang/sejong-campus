"use client";

import { useMediaQuery } from "@mantine/hooks";
import Link from "next/link";
import { useRouter, useSearchParams } from "next/navigation";
import { useState } from "react";
import { BackLink } from "@/components/BackLink";
import c from "@/components/community/community.module.css";
import { Icon } from "@/components/Icon";
import { Skeleton, THREE, Waiting } from "@/components/Skeleton";
import { SectionFailed } from "@/components/state/AppStates";
import { TodoCalendar } from "@/components/todo/TodoCalendar";
import { TodoList } from "@/components/todo/TodoList";
import { TodoSheet } from "@/components/todo/TodoSheet";
import s from "@/components/todo/todo.module.css";
import ui from "@/components/ui.module.css";
import { createTodo, type Todo, type TodoCategory, type TodoCount, type TodoDay } from "@/lib/api";
import { addDays, addMonths, dayName, fullDayName, isDay, TODOS, weekOf } from "@/lib/todo";
import { useToday, useTodoDay } from "@/lib/useTodoDay";

/** 약속은 체크하는 일이 아니라서 세지 않는다 */
function countOf({ date, categories, deadlines }: TodoDay): TodoCount {
  const done = [...categories.flatMap((it) => it.todos), ...deadlines.tasks].map((it) => it.done === true);
  return { date, total: done.length, done: done.filter(Boolean).length };
}

function Title({ count, isToday }: { count?: TodoCount; isToday: boolean }) {
  if (!count) return <h1><Skeleton w="8em" /></h1>;
  if (!count.total) return <h1>{isToday ? "오늘은 뭐부터 할까요?" : "이 날의 할 일을 적어 보세요"}</h1>;
  const left = count.total - count.done;
  return <h1>{left ? <>할 일이 <em>{left}개</em> 남았어요</> : "할 일을 모두 했어요"}</h1>;
}

/** 할 일. 고른 날은 주소의 day에 있고, 없으면 오늘이다 */
export default function TodosPage() {
  const router = useRouter(), asked = useSearchParams().get("day"), today = useToday(), day = isDay(asked) ? asked : today;
  const wide = useMediaQuery("(min-width: 761px)", false, { getInitialValueInEffect: false });
  // 한 달과, 앞뒤 달에 걸친 한 주를 함께 받는다
  const first = `${day.slice(0, 7)}-01`, last = addDays(addMonths(first, 1), -1), week = weekOf(day);
  const { value, error, counts, toggle, run, retry } = useTodoDay(day, first < week[0] ? first : week[0], last > week[6] ? last : week[6]);
  const [opened, setOpened] = useState<{ todo: Todo; category: TodoCategory } | null>(null);
  const go = (next: string) => { if (isDay(next)) router.replace(next === today ? TODOS : `${TODOS}?day=${next}`, { scroll: false }); };
  const count = value && countOf(value);
  return (
    <div className={s.page}>
      <div className={`${s.top} ${s.main}`}>
        <span className={s.back}><BackLink className={`${c.back} hit`} /></span>
        {error ? <h1>할 일</h1> : <Title count={count} isToday={day === today} />}
        <nav className={s.links} aria-label="할 일 메뉴"><Link href={`${TODOS}/friends`} className={ui.btn}>친구의 할 일</Link><Link href={`${TODOS}/categories`} className={ui.btn}>분류 고치기</Link></nav>
      </div>
      <p className={s.when}>{fullDayName(day)}</p>
      <div className={s.cols}>
        <TodoCalendar day={day} today={today} counts={count ? { ...counts, [day]: count } : counts} wide={wide} onPick={go} />
        <section className={s.day} aria-label={fullDayName(day)}>
          <h2>{dayName(day)}</h2>
          {error ? <SectionFailed message={`할 일을 불러오지 못했어요. ${error}`} onRetry={retry} />
            : !value || !count ? <Waiting><div className={s.group}><h3><Skeleton w="5em" /></h3><ul>{THREE.map((i) => <li key={i} className={s.adding}><Skeleton w="26px" h="26px" /><Skeleton w={i % 2 ? "45%" : "60%"} /></li>)}</ul></div></Waiting>
            : (
              <>
                <TodoList value={value} onToggle={toggle} onOpen={(todo, category) => setOpened({ todo, category })} onAdd={(categoryId, content) => run(() => createTodo({ categoryId, content, date: day, repeatDays: [] }))} />
                {!count.total && value.deadlines.shown && !value.deadlines.connected ? (
                  <Link href="/courses/connect" className={s.connect}><span><strong>과제 마감도 함께 볼까요?</strong><small>집현캠퍼스를 연결하면 마감일에 넣어 드려요</small></span><Icon name="next" size={20} /></Link>
                ) : null}
              </>
            )}
        </section>
      </div>
      {opened && value ? <TodoSheet todo={opened.todo} category={opened.category} categories={value.categories} day={day} today={today} run={run} onGo={go} onClose={() => setOpened(null)} /> : null}
    </div>
  );
}
