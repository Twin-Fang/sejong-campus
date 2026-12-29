"use client";

import { useState, type FormEvent } from "react";
import { Button } from "@/components/Button";
import { Sheet } from "@/components/community/Sheet";
import g from "@/components/game/game.module.css";
import { TextField } from "@/components/TextField";
import { joinQuizRoom, type QuizRoom } from "@/lib/api";
import { attempt } from "@/lib/community";
import { firstNickname, keepNickname } from "@/lib/game";
import { NICKNAME_LENGTH } from "@/lib/quiz";

/** 방에서 쓸 이름을 정하고 들어간다. 닫으면 구경한다 */
export function JoinSheet({ room: { id, nicknameAllowed }, name, onJoined, onClose }: { room: QuizRoom; /** 로그인한 학생의 이름 */ name: string; onJoined: (room: QuizRoom) => void; onClose: () => void }) {
  const [nickname, setNickname] = useState(() => firstNickname(name, NICKNAME_LENGTH)), [busy, setBusy] = useState(false), ready = !busy && (!nicknameAllowed || nickname.trim() !== "");
  async function join(e?: FormEvent) {
    e?.preventDefault();
    if (!ready) return;
    setBusy(true);
    const joined = await attempt(async () => {
      const next = await joinQuizRoom(id, nicknameAllowed ? nickname.trim() : null);
      if (nicknameAllowed) keepNickname(nickname.trim());
      onJoined(next);
    });
    if (!joined) setBusy(false);
  }
  return (
    <Sheet title={nicknameAllowed ? "방에서 어떤 이름을 쓸까요?" : "실명으로 함께해요"} onClose={onClose}
      desc={nicknameAllowed ? "별명을 써도 돼요. 학번과 프로필은 보이지 않아요." : `이 방은 모두 실명을 써요. 방에 있는 사람에게 학교에 등록된 이름(${name})이 보여요. 같은 이름이 있으면 학과도 함께 보여요.`}
      form={nicknameAllowed ? <form onSubmit={(e) => void join(e)}><TextField label="방에서 쓸 이름" maxLength={NICKNAME_LENGTH} autoComplete="off" value={nickname} onChange={(e) => setNickname(e.target.value)} /></form> : null}
      action={<Button variant="danger" className={g.done} disabled={!ready} onClick={() => void join()}>함께하기</Button>} />
  );
}
