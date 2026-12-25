"use client";

import Link from "next/link";
import { useState } from "react";
import { BackLink } from "@/components/BackLink";
import { Button } from "@/components/Button";
import chat from "@/components/chat/chat.module.css";
import c from "@/components/community/community.module.css";
import { Icon } from "@/components/Icon";
import { Skeleton, THREE, Waiting } from "@/components/Skeleton";
import { LoadFailed } from "@/components/state/AppStates";
import { CategorySheet } from "@/components/todo/CategorySheet";
import { Dot } from "@/components/todo/Check";
import s from "@/components/todo/todo.module.css";
import ui from "@/components/ui.module.css";
import { getTodoSetting, putTodoCategory, putTodoCategoryOrder, putTodoDeadlines, type TodoCategory } from "@/lib/api";
import { attempt } from "@/lib/community";
import { TODOS } from "@/lib/todo";
import { useLoad } from "@/lib/useLoad";

const MAX_CATEGORIES = 20;

/** 할 일의 분류: 더하기, 이름과 색, 순서, 친구 공개와 집현캠퍼스 마감 보이기 */
export default function TodoCategoriesPage() {
  const { value, error, retry } = useLoad(getTodoSetting), [last, setLast] = useState(value);
  const [opened, setOpened] = useState<TodoCategory | "new" | null>(null), [sorting, setSorting] = useState(false), [busy, setBusy] = useState(false);
  // 다시 받는 동안 앞의 목록을 그대로 보인다
  if (value && value !== last) setLast(value);
  const setting = value ?? last;
  if (error) return <LoadFailed title="분류를 불러오지 못했어요" desc={error} />;
  const categories = setting?.categories ?? [], isFull = categories.length >= MAX_CATEGORIES;
  async function change(action: () => Promise<unknown>) {
    setBusy(true);
    if (await attempt(action)) retry();
    setBusy(false);
  }
  function move(index: number, by: number) {
    const ids = categories.map((it) => it.id);
    [ids[index], ids[index + by]] = [ids[index + by], ids[index]];
    return change(() => putTodoCategoryOrder(ids));
  }
  return (
    <div className={`${s.page} ${s.narrow}`}>
      <BackLink className={`${c.back} hit`} home={TODOS} />
      <div className={s.top}>
        <h1>분류</h1>
        <div className={s.links}>
          {categories.length > 1 ? <Button aria-pressed={sorting} onClick={() => setSorting(!sorting)}>{sorting ? "순서 다 바꿨어요" : "순서 바꾸기"}</Button> : null}
          <Button disabled={!setting || isFull} onClick={() => setOpened("new")}>분류 더하기</Button>
        </div>
      </div>
      <p className={s.about}>{isFull ? `분류는 ${MAX_CATEGORIES}개까지 만들 수 있어요.` : "친구에게 보여 줄 분류를 골라요. 처음에는 나만 볼 수 있어요."}</p>
      {!setting ? <Waiting><ul className={s.list}>{THREE.map((i) => <li key={i}><Skeleton w="50%" /></li>)}</ul></Waiting> : (
        <>
          <ul className={s.list}>
            {categories.map((it, i) => {
              const about = <span><strong>{it.name}</strong><small>{it.friendsVisible ? "친구가 볼 수 있어요" : "나만 봐요"}</small></span>;
              return (
                <li key={it.id}>
                  {sorting ? (
                    <>
                      <div className={s.name}><Dot tone={it.tone} />{about}</div>
                      <button type="button" className={`${s.icon} ${s.up}`} aria-label={`${it.name} 위로`} aria-disabled={busy} disabled={i === 0} onClick={() => { if (!busy) void move(i, -1); }}><Icon name="down" /></button>
                      <button type="button" className={s.icon} aria-label={`${it.name} 아래로`} aria-disabled={busy} disabled={i === categories.length - 1} onClick={() => { if (!busy) void move(i, 1); }}><Icon name="down" /></button>
                    </>
                  ) : (
                    <>
                      <button type="button" className={s.name} aria-label={`${it.name} 고치기`} onClick={() => setOpened(it)}><Dot tone={it.tone} />{about}</button>
                      <button type="button" className={s.switch} role="switch" aria-checked={it.friendsVisible} aria-label={`${it.name}, 친구에게 보여 주기`} disabled={busy} onClick={() => void change(() => putTodoCategory(it.id, { name: it.name, tone: it.tone, friendsVisible: !it.friendsVisible }))}><i className={chat.switch} aria-hidden="true" /></button>
                    </>
                  )}
                </li>
              );
            })}
          </ul>
          <section className={s.setting}>
            <div className={s.name}>
              <span style={{ flex: 1 }}><strong>과제와 영상 마감 보이기</strong><small>{setting.connected ? "집현캠퍼스 마감을 할 일에 넣어요. 친구에게는 보이지 않아요." : "집현캠퍼스를 연결하면 마감을 할 일에 넣어 드려요. 친구에게는 보이지 않아요."}</small></span>
              {setting.connected ? <button type="button" className={s.switch} role="switch" aria-checked={setting.showDeadlines} aria-label="과제와 영상 마감 보이기" disabled={busy} onClick={() => void change(() => putTodoDeadlines(!setting.showDeadlines))}><i className={chat.switch} aria-hidden="true" /></button>
                : <Link href="/courses/connect" className={ui.btn} style={{ flex: "none", textDecoration: "none" }}>연결하기</Link>}
            </div>
          </section>
          {opened ? <CategorySheet category={opened === "new" ? undefined : opened} count={categories.length} onSaved={retry} onClose={() => setOpened(null)} /> : null}
        </>
      )}
    </div>
  );
}
