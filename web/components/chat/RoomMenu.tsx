"use client";

import Link from "next/link";
import { usePathname, useRouter, useSearchParams } from "next/navigation";
import { useEffect, useRef, useState } from "react";
import { Button } from "@/components/Button";
import c from "@/components/community/community.module.css";
import { Sheet } from "@/components/community/Sheet";
import { Dialog } from "@/components/Dialog";
import { Icon } from "@/components/Icon";
import { blockChatParticipant, leaveChat, setChatMuted, type ChatMessage, type ChatParticipant, type ChatRoomDetail } from "@/lib/api";
import { onlyName, previewOf, refreshRooms } from "@/lib/chat";
import { attempt } from "@/lib/community";
import { MEETS } from "@/lib/meet";
import { toast } from "@/lib/toast";
import type { ChatRoomState } from "@/lib/useChatRoom";
import { usePhone } from "@/lib/usePhone";
import { whenLabel } from "@/lib/when";
import { ChatFace, RoomFace } from "./ChatFace";
import s from "./chat.module.css";
import { Drawer } from "./Drawer";
import { ReportSheet } from "./MessageMenu";
import { RoomInfo } from "./RoomInfo";

const REPORTABLE = 20;
type Step = { name: "menu" | "messages" | "leave" } | { name: "reason"; message: ChatMessage } | { name: "block"; person: ChatParticipant };

/** 채팅방의 서랍. 휴대폰 폭에서는 화면을 다 덮는 방 정보이고, 주소에 ?info를 붙여 뒤로 가기로 닫힌다(세종캠퍼스와 회장단의 방에는 나가기가 없다): 팀 채팅방에 초대하기, 팀과 같이 하기의 약속 시간 정하기, 대화 상대와 차단, 신고, 나가기, 알림. 신고는 메시지 하나를 골라서 한다 */
export function RoomMenu({ chat, detail: { room, participants }, about, home, leaveDesc }: { chat: ChatRoomState; detail: ChatRoomDetail; /** 이름 아래의 한 줄 */ about: string | null; home: string; leaveDesc: string }) {
  const router = useRouter(), [step, setStep] = useState<Step | null>(null), [busy, setBusy] = useState(false);
  const phone = usePhone(), path = usePathname(), info = useSearchParams().has("info"), closing = useRef(false), opener = useRef<HTMLButtonElement>(null);
  const close = () => setStep(null), group = room.peer === null;
  const others = participants.filter((it) => it.id !== room.myParticipantId && !it.blocked);
  const said = chat.messages.filter((it) => it.type === "MESSAGE" && it.senderId && it.senderId !== room.myParticipantId).slice(-REPORTABLE).reverse();
  async function run(action: () => Promise<unknown>, done?: string) {
    setBusy(true);
    const ok = await attempt(action);
    setBusy(false);
    if (ok && done) { close(); toast(done); }
    return ok;
  }
  const mute = (done?: string) => run(async () => { await setChatMuted(room.id, !room.muted); await chat.reloadRoom(); void refreshRooms(); }, done);
  // 연 만큼 뒤로 가서, 다음에 뒤로 가면 목록이 나오게 한다. 두 번 눌러도 한 번만 간다
  async function closeInfo() {
    if (closing.current) return;
    closing.current = true;
    if (history.state?.info) await new Promise((done) => { addEventListener("popstate", done, { once: true }); history.back(); });
    else history.replaceState(null, "", path);
    closing.current = false;
  }
  useEffect(() => {
    const button = opener.current;
    if (info) return () => button?.focus({ preventScroll: true });
  }, [info]);
  async function leave() {
    if (!await run(() => leaveChat(room.id), "채팅방에서 나갔어요")) return;
    void refreshRooms();
    if (info) await closeInfo();
    router.replace(home);
  }
  const title = room.peer ? onlyName(room.peer) : room.title, hide = info ? () => void closeInfo() : close;
  const invite = room.kind === "TEAM_GROUP" ? `${home}/${room.id}/invite` : null, meet = room.kind === "TEAM_GROUP" || room.kind === "GATHER_GROUP" ? `${MEETS}/new?room=${room.id}` : null, leavable = room.kind !== "CLUB_LEADER_GROUP";
  const count = <h3>대화 상대 <span>{participants.length}<span className={s.hidden}>명</span></span></h3>;
  const people = participants.map((it) => <li key={it.id}><ChatFace code={it.avatar} photo={it.photoUrl} size={phone ? 39 : 36} /><span>{it.name}{it.badge ? <b>{it.badge}</b> : null}{it.id === room.myParticipantId ? <small>나</small> : phone && it.blocked ? <small>차단했어요</small> : null}</span>{others.includes(it) ? <button type="button" className={c.iconButton} aria-label={`${it.name} 님 차단하기`} onClick={() => setStep({ name: "block", person: it })}><Icon name="more" size={20} /></button> : null}</li>);
  const report = said.length ? <button type="button" className={s.drawerRow} onClick={() => setStep({ name: "messages" })}><Icon name="alert" size={20} />신고하기</button> : null;
  return (
    <>
      <button ref={opener} type="button" className={c.iconButton} aria-label={phone ? "채팅방 정보 보기" : "채팅방 서랍 열기"} aria-haspopup="dialog" onClick={() => (phone ? history.pushState({ info: true }, "", `${path}?info`) : setStep({ name: "menu" }))}><Icon name="list" size={22} /></button>
      {!info && step?.name !== "menu" ? null : phone ? (
        <RoomInfo face={<RoomFace room={room} size={80} />} title={title} about={about} onClose={hide}
          tool={<button type="button" className={c.iconButton} role="switch" aria-checked={!room.muted} aria-label="채팅 알림" disabled={busy} onClick={() => void mute(room.muted ? "이 채팅방의 알림을 켰어요" : "이 채팅방의 알림을 껐어요")}><Icon name={room.muted ? "mute" : "bell"} size={22} /></button>}>
          {meet ? <section><Link href={meet} className={s.drawerRow}><Icon name="calendar" size={20} />약속 시간 정하기</Link></section> : null}
          <section>
            {count}
            {invite ? <Link href={invite} className={`${s.drawerRow} ${s.invite}`}><span><Icon name="plus" size={20} /></span>초대하기</Link> : null}
            <ul className={s.people}>{people}</ul>
          </section>
          {report || leavable ? <section>{report}{leavable ? <button type="button" className={`${s.drawerRow} ${s.leave}`} onClick={() => setStep({ name: "leave" })}><Icon name="door" size={20} />나가기</button> : null}</section> : null}
        </RoomInfo>
      ) : (
        <Drawer title={title} onClose={hide} foot={<>
          {leavable ? <button type="button" className={s.leave} onClick={() => setStep({ name: "leave" })}><Icon name="door" size={20} />나가기</button> : <span />}
          <button type="button" role="switch" aria-checked={!room.muted} aria-label="채팅 알림" disabled={busy} onClick={() => void mute()}><Icon name={room.muted ? "mute" : "bell"} size={20} />{room.muted ? "알림 꺼짐" : "알림 켜짐"}</button>
        </>}>
          {invite ? <Link href={invite} className={s.drawerRow}><Icon name="plus" size={20} />초대하기</Link> : null}
          {meet ? <Link href={meet} className={s.drawerRow}><Icon name="calendar" size={20} />약속 시간 정하기</Link> : null}
          {count}
          <ul className={s.people}>{people}</ul>
          {report}
        </Drawer>
      )}
      {step?.name === "messages" ? (
        <Sheet key="messages" title="어떤 메시지를 신고할까요?" onClose={close}>
          <div className={s.choices}>{said.map((it) => <button key={it.id} type="button" onClick={() => setStep({ name: "reason", message: it })}><span><span className={s.clip}>{previewOf(it)}</span><small>{group ? `${it.sender} · ` : ""}{whenLabel(it.createdAt)}</small></span></button>)}</div>
        </Sheet>
      ) : null}
      {step?.name === "reason" ? (
        <ReportSheet key="reason" message={step.message} onClose={close} />
      ) : null}
      {step?.name === "block" ? (
        <Sheet key="block" title="이 학생을 차단할까요?" desc={`${step.person.name} 님의 메시지와 글, 댓글이 보이지 않아요. 내 정보에서 언제든 풀 수 있어요.`} onClose={close}
          action={<Button variant="danger" disabled={busy} onClick={() => void run(async () => { await blockChatParticipant(room.id, step.person.id); await chat.reload(step.person.id); void refreshRooms(); }, "차단했어요")}>차단하기</Button>} />
      ) : null}
      <Dialog open={step?.name === "leave"} onClose={close} title="채팅방에서 나갈까요?"
        actions={<><Button onClick={close}>닫기</Button><Button variant="danger" disabled={busy} onClick={() => void leave()}>나가기</Button></>}>
        {leaveDesc}
      </Dialog>
    </>
  );
}
