"use client";

import Link from "next/link";
import { useRouter, useSearchParams } from "next/navigation";
import { useCallback, useState } from "react";
import { BackLink } from "@/components/BackLink";
import { Button } from "@/components/Button";
import c from "@/components/community/community.module.css";
import { Face } from "@/components/Face";
import { Icon } from "@/components/Icon";
import { Skeleton, THREE, Waiting } from "@/components/Skeleton";
import { LoadFailed, SectionFailed } from "@/components/state/AppStates";
import { Box, Dot } from "@/components/todo/Check";
import s from "@/components/todo/todo.module.css";
import ui from "@/components/ui.module.css";
import { getFriendTodoDay, getTodoFriends, setTodoCheer, type FriendTodo, type TodoFriend } from "@/lib/api";
import { attempt } from "@/lib/community";
import { TODOS } from "@/lib/todo";
import { useLoad } from "@/lib/useLoad";
import { useToday } from "@/lib/useTodoDay";

/** 한 할 일에는 하루 한 번 응원하고, 다시 누르면 취소한다 */
function Cheer({ todo, day }: { todo: FriendTodo; day: string }) {
  const [cheered, setCheered] = useState(todo.cheered), [busy, setBusy] = useState(false);
  async function toggle() {
    setBusy(true);
    setCheered(!cheered);
    if (!await attempt(() => setTodoCheer(todo.id, day, !cheered))) setCheered(cheered);
    setBusy(false);
  }
  return <Button className={s.cheer} aria-pressed={cheered} aria-label={`${todo.content} ${cheered ? "응원했어요. 누르면 취소해요" : "응원하기"}`} aria-disabled={busy} onClick={() => { if (!busy) void toggle(); }}>{cheered ? "응원했어요" : "응원하기"}</Button>;
}

/** 고른 친구가 보여 주기로 한 오늘의 할 일 */
function Shared({ friend: { memberId, name }, day }: { friend: TodoFriend; day: string }) {
  const { value, error, retry } = useLoad(useCallback(() => getFriendTodoDay(memberId, day), [memberId, day]));
  if (error) return <SectionFailed message={`${name} 님의 할 일을 불러오지 못했어요. ${error}`} onRetry={retry} />;
  if (!value) return <Waiting><h2><Skeleton w="60%" /></h2><ul className={s.list}>{THREE.map((i) => <li key={i}><Skeleton w="50%" /></li>)}</ul></Waiting>;
  const categories = value.categories.filter((it) => it.todos.length), todos = categories.flatMap((it) => it.todos), done = todos.filter((it) => it.done).length;
  if (!todos.length) return <><h2>{name} 님의 할 일을 기다리고 있어요</h2><p className={s.note}>친구에게 보여 주기로 한 오늘의 할 일이 생기면 여기에 보여요.</p></>;
  return (
    <>
      <h2>{done ? `${name} 님은 오늘 ${done}개를 했어요` : `${name} 님의 오늘 할 일은 ${todos.length}개예요`}</h2>
      {categories.map((category) => (
        <div key={category.id} className={`${s.group} ${s.shared}`}>
          <h3><Dot tone={category.tone} /><span>{category.name}</span></h3>
          <ul>{category.todos.map((todo) => <li key={todo.id} data-done={todo.done ? "" : undefined}><Box done={todo.done} tone={category.tone} /><strong>{todo.content}</strong>{todo.done ? <Cheer todo={todo} day={day} /> : null}</li>)}</ul>
        </div>
      ))}
    </>
  );
}

/** 친구의 할 일. 고른 친구는 주소의 friend에 있고, 없으면 첫 친구다 */
export default function FriendTodosPage() {
  const router = useRouter(), asked = useSearchParams().get("friend"), day = useToday(), { value: friends, error } = useLoad(getTodoFriends);
  if (error) return <LoadFailed title="친구의 할 일을 불러오지 못했어요" desc={error} />;
  const chosen = friends?.find((it) => it.memberId === asked) ?? friends?.[0];
  return (
    <div className={s.page}>
      <BackLink className={`${c.back} hit`} home={TODOS} />
      <h1>친구의 할 일</h1>
      {!friends ? <Waiting><ul className={s.list}>{THREE.map((i) => <li key={i}><Skeleton w="44px" h="44px" radius="16" /><Skeleton w="30%" /></li>)}</ul></Waiting>
        : !chosen ? <p className={s.note}>친구를 추가하면 서로 보여 주기로 한 할 일을 보고 응원할 수 있어요.<br /><Link href="/friends" className={ui.btn}>친구 추가하기</Link></p>
        : (
          <div className={s.friends}>
            <ul className={s.people} aria-label="친구">
              {friends.map((it) => (
                <li key={it.memberId}><button type="button" aria-pressed={it === chosen} onClick={() => router.replace(`${TODOS}/friends?friend=${it.memberId}`, { scroll: false })}>
                  <Face code={it.avatar} photo={it.photoUrl} size={48} /><span><strong>{it.name}</strong><small>{it.doneCount ? <><i>오늘 </i>{it.doneCount}개<i>를 했어요</i></> : <i>{it.major}</i>}</small></span>{it === chosen ? <Icon name="check" size={20} /> : null}
                </button></li>
              ))}
            </ul>
            <section aria-label={`${chosen.name} 님의 할 일`}><Shared key={chosen.memberId} friend={chosen} day={day} /></section>
          </div>
        )}
    </div>
  );
}
