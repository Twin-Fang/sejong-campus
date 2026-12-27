"use client";

import { useState } from "react";
import { Sheet } from "@/components/community/Sheet";
import { Icon } from "@/components/Icon";
import ui from "@/components/ui.module.css";
import type { EcampusTask } from "@/lib/api";
import { aboutTask, dueLabel, fullTime, groupTasks, isOver, isUrgent, stateLabel, TASK_KIND, titleOf } from "@/lib/ecampus";
import s from "./course.module.css";

const FIRST = 4;

/** 과제나 영상을 누르면 나오는 창. 제출과 시청은 집현캠퍼스에서 한다 */
export function TaskSheet({ tasks, onClose }: { tasks: EcampusTask[]; onClose: () => void }) {
  const [first] = tasks, many = tasks.length > 1;
  const link = (it: EcampusTask, label: React.ReactNode, className?: string) => <a key={it.id} href={it.url} target="_blank" rel="noopener noreferrer" className={className} onClick={onClose}>{label}</a>;
  return (
    <Sheet title={many ? `영상 ${tasks.length}개` : first.title} desc={[first.courseName, TASK_KIND[first.kind], first.endsAt && `${fullTime(first.endsAt)}까지`].filter(Boolean).join(" · ")} onClose={onClose}
      action={many ? undefined : link(first, "집현캠퍼스에서 열기", `${ui.btn} ${ui.danger} ${s.open}`)}>
      {many ? tasks.map((it) => link(it, <><span>{it.title}<small>집현캠퍼스에서 열기</small></span><Icon name="next" size={20} /></>)) : null}
    </Sheet>
  );
}

/** 가까운 마감. 가장 급한 하나는 바탕색을 깔고, 나머지는 줄로 둔다 */
export function Deadlines({ tasks }: { tasks: EcampusTask[] }) {
  const [picked, setPicked] = useState<EcampusTask[] | null>(null), [all, setAll] = useState(false);
  const groups = groupTasks(tasks), shown = all ? groups : groups.slice(0, FIRST);
  return (
    <>
      <ul className={s.due}>
        {shown.map((group, i) => {
          const [first] = group, lead = i === 0 && isUrgent(first);
          return (
            <li key={first.id} data-lead={lead ? "" : undefined}>
              <button type="button" onClick={() => setPicked(group)}>
                <span><b data-hot={isUrgent(first) ? "" : undefined}>{lead ? <Icon name="clock" size={20} /> : null}{dueLabel(first.endsAt)}</b><strong>{titleOf(group)}</strong><small>{aboutTask(first)}{lead && first.done === false ? (first.kind === "VIDEO" ? " · 아직 다 보지 않았어요" : " · 아직 내지 않았어요") : ""}</small></span>
                <Icon name="next" size={20} />
              </button>
            </li>
          );
        })}
      </ul>
      {groups.length > shown.length ? <button type="button" className={s.more} onClick={() => setAll(true)}>{groups.length - shown.length}개 더 보기</button> : null}
      {picked ? <TaskSheet tasks={picked} onClose={() => setPicked(null)} /> : null}
    </>
  );
}

/** 과목 하나의 할 일. 끝냈거나 지난 것은 흐리게 뒤에 둔다 */
export function Todos({ tasks }: { tasks: EcampusTask[] }) {
  const [picked, setPicked] = useState<EcampusTask[] | null>(null), [all, setAll] = useState(false);
  const rows = tasks.filter((it) => !isOver(it)), shown = all ? tasks : tasks.slice(0, Math.max(rows.length, FIRST));
  return (
    <>
      <ul className={s.rows}>
        {shown.map((it) => (
          <li key={it.id} data-over={isOver(it) ? "" : undefined}>
            <button type="button" onClick={() => setPicked([it])}>
              <Icon name={it.kind === "VIDEO" ? "play" : "todo"} />
              <span><strong>{it.title}</strong><small>{[TASK_KIND[it.kind], it.endsAt && `${fullTime(it.endsAt)}까지`].filter(Boolean).join(" · ")}</small></span>
              <em data-hot={!isOver(it) && isUrgent(it) ? "" : undefined}>{stateLabel(it)}</em>
            </button>
          </li>
        ))}
      </ul>
      {tasks.length > shown.length ? <button type="button" className={s.more} onClick={() => setAll(true)}>지난 할 일 {tasks.length - shown.length}개 더 보기</button> : null}
      {picked ? <TaskSheet tasks={picked} onClose={() => setPicked(null)} /> : null}
    </>
  );
}
