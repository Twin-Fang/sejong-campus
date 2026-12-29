"use client";

import Link from "next/link";
import { useCallback, useEffect } from "react";
import ui from "@/components/ui.module.css";
import { getHostingQuizRooms } from "@/lib/api";
import { quizRoomPath } from "@/lib/quiz";
import { useLoad } from "@/lib/useLoad";
import { Wait } from "./parts";
import s from "./quiz.module.css";

/** 내가 만들어 두고 나온 방. 없거나 받지 못하면 자리를 차지하지 않는다 */
export function Hosting() {
  const { value, retry } = useLoad(useCallback(() => getHostingQuizRooms().then((rooms) => ({ rooms, ahead: rooms.length ? Date.parse(rooms[0].now) - performance.now() : 0 })), []));
  const ahead = value?.ahead ?? 0, now = useCallback(() => performance.now() + ahead, [ahead]);
  const first = value?.rooms.length ? Math.min(...value.rooms.map((it) => Date.parse(it.hostDeadline))) : null;
  // 기다리는 시간이 끝난 방은 뺀다
  useEffect(() => {
    if (first === null) return;
    const timer = setTimeout(retry, Math.max(1000, first - now()));
    return () => clearTimeout(timer);
  }, [first, now, retry]);
  if (!value?.rooms.length) return null;
  return (
    <section className={s.hosting}>
      <h2>진행하던 방</h2>
      <ul className={s.list}>{value.rooms.map((it) => <li key={it.id} className={s.quiz}><span>{it.name}<small>{it.hostConnected ? "다른 화면에서 진행하고 있어요" : <><Wait until={it.hostDeadline} now={now} /> 안에 돌아가면 이어서 할 수 있어요</>}</small></span><Link href={quizRoomPath(it.id)} className={`${ui.btn} ${ui.danger}`}>돌아가기</Link></li>)}</ul>
    </section>
  );
}
