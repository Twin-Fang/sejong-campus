"use client";

import Link from "next/link";
import { useRouter } from "next/navigation";
import { useState } from "react";
import { Button } from "@/components/Button";
import { Dialog } from "@/components/Dialog";
import { Icon } from "@/components/Icon";
import { SectionFailed } from "@/components/state/AppStates";
import ui from "@/components/ui.module.css";
import { enterCourseChat, getCourseChats, type CourseChat } from "@/lib/api";
import { CHAT } from "@/lib/chat";
import { attempt } from "@/lib/community";
import { useLoad } from "@/lib/useLoad";
import s from "./chat.module.css";

/** 과목 채팅방 하나. 들어가기 전에는 인원만 보인다. title이 없으면 과목 이름 대신 인원을 크게 적는다 */
export function CourseRoom({ chat, title }: { chat: CourseChat; title?: string }) {
  const router = useRouter(), [asking, setAsking] = useState(false), [busy, setBusy] = useState(false);
  const count = chat.memberCount ? `${chat.memberCount}명이 함께 있어요` : "먼저 들어가 이야기를 시작해 보세요";
  async function enter() {
    setBusy(true);
    // 넓은 화면에서는 방을 열어도 목록이 남아 있어 창을 닫는다
    if (await attempt(async () => router.push(`${CHAT}/${(await enterCourseChat(chat)).id}`))) setAsking(false);
    setBusy(false);
  }
  return (
    <div className={s.course}>
      <Icon name="talk" />
      <span><strong>{title ?? count}</strong><small>{title ? `${chat.section}분반 · ${count}` : "같은 분반 학생만 들어올 수 있어요"}</small></span>
      <Button disabled={busy} onClick={() => (chat.roomId ? router.push(`${CHAT}/${chat.roomId}`) : setAsking(true))}>{chat.roomId ? "대화 보기" : "들어가기"}</Button>
      <Dialog open={asking} onClose={() => setAsking(false)} title={`${chat.name} 채팅방에 들어갈까요?`} actions={<><Button onClick={() => setAsking(false)}>닫기</Button><Button variant="danger" disabled={busy} onClick={() => void enter()}>들어가기</Button></>}>
        방에 있는 학생에게 내 이름과 학과가 보여요. 언제든 나갈 수 있어요.
      </Dialog>
    </div>
  );
}

/** 아직 들어가지 않은 이번 학기 과목의 채팅방. joined는 이미 들어간 방의 수다 */
export function CourseRooms({ joined }: { joined: number }) {
  const { value, error, retry } = useLoad(getCourseChats), rest = value?.filter((it) => !it.roomId);
  if (error) return <SectionFailed className={s.empty} message={`과목 채팅방을 불러오지 못했어요. ${error}`} onRetry={retry} />;
  if (!rest) return null;
  if (!rest.length) return joined ? null : <div className={s.empty}><Icon name="talk" size={40} /><h2>같은 수업을 듣는 학생과 이야기해요</h2><p>이번 학기 시간표를 받으면 과목 채팅방에 들어갈 수 있어요.</p><Link href="/me#time" className={ui.btn}>시간표 받기</Link></div>;
  return <section className={s.courses}><h2>들어갈 수 있는 과목</h2>{rest.map((it) => <CourseRoom key={`${it.courseNumber}-${it.section}`} chat={it} title={it.name} />)}</section>;
}
