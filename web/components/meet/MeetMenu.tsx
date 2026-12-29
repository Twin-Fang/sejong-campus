"use client";

import Link from "next/link";
import { useRouter } from "next/navigation";
import { useState } from "react";
import { Button } from "@/components/Button";
import c from "@/components/community/community.module.css";
import { Sheet } from "@/components/community/Sheet";
import { Dialog } from "@/components/Dialog";
import { Face } from "@/components/Face";
import { Icon } from "@/components/Icon";
import ui from "@/components/ui.module.css";
import { deleteMeet, leaveMeet, type Meet } from "@/lib/api";
import { attempt } from "@/lib/community";
import { MEETS } from "@/lib/meet";
import { toast } from "@/lib/toast";
import s from "./meet.module.css";

/** 방 이름 옆의 버튼과 점 세 개. 만든 사람은 고치고 지우고, 참여한 사람은 나간다 */
export function MeetMenu({ meet, onMove }: { meet: Meet; /** 다른 화면으로 가기 전에 부른다. 저장하지 않은 것이 있으면 묻는다 */ onMove: (go: () => void) => void }) {
  const { id, creator, participants, confirmed } = meet, router = useRouter(), [open, setOpen] = useState<"menu" | "members" | "end" | null>(null), [busy, setBusy] = useState(false), home = `${MEETS}/${id}`;
  const close = () => setOpen(null);
  const go = (href: string) => ({ href, onClick: (e: React.MouseEvent) => { e.preventDefault(); close(); onMove(() => router.push(href)); } });
  async function end() {
    setBusy(true);
    const ok = await attempt(() => (creator ? deleteMeet(id) : leaveMeet(id)));
    setBusy(false);
    if (!ok) return;
    toast(creator ? "약속을 지웠어요" : "약속에서 나갔어요", "undone");
    router.replace(MEETS);
  }
  const canFix = !confirmed && participants.some((it) => it.me && it.responded);
  return (
    <div className={s.acts}>
      {canFix ? <Link {...go(`${home}/mine`)} className={`${ui.btn} ${s.btn}`}>내 시간 고치기</Link> : null}
      <Link {...go(`${home}/invite`)} className={`${ui.btn} ${s.btn}${canFix ? ` ${s.wide}` : ""}`}>초대하기</Link>
      {creator ? <Link {...go(`${home}/edit`)} className={`${ui.btn} ${s.btn} ${s.wide}`}>약속 고치기</Link> : null}
      <button type="button" className={c.iconButton} aria-label="약속 더 보기" onClick={() => setOpen("menu")}><Icon name="more" size={22} /></button>
      {open === "menu" ? (
        <Sheet key="menu" title="무엇을 할까요?" onClose={close}>
          <button type="button" onClick={() => setOpen("members")}>함께하는 사람<small>{participants.length}명</small></button>
          <Link {...go(`${home}/invite`)}>초대하기</Link>
          {creator ? <Link {...go(`${home}/edit`)}>약속 고치기</Link> : null}
          <button type="button" onClick={() => setOpen("end")}>{creator ? "약속 지우기" : "약속에서 나가기"}</button>
        </Sheet>
      ) : null}
      {open === "members" ? (
        <Sheet key="members" title={`${participants.length}명이 함께해요`} onClose={close}>
          <ul className={s.members}>{participants.map((it) => <li key={it.memberId}><Face code={it.avatar} photo={it.photoUrl} size={40} /><span>{it.name}{it.me ? " (나)" : ""}</span><small>{it.responded ? "시간을 골랐어요" : "아직 고르기 전이에요"}</small></li>)}</ul>
        </Sheet>
      ) : null}
      <Dialog open={open === "end"} onClose={close} title={creator ? "약속을 지울까요?" : "약속에서 나갈까요?"} actions={<><Button onClick={close}>닫기</Button><Button variant="danger" disabled={busy} onClick={() => void end()}>{creator ? "지우기" : "나가기"}</Button></>}>
        {creator ? "모두가 고른 시간도 함께 지워지고 되돌릴 수 없어요." : "내가 고른 시간은 지워져요. 초대 링크로 다시 들어올 수 있어요."}
      </Dialog>
    </div>
  );
}
