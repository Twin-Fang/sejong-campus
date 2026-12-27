"use client";

import { useRouter, useSearchParams } from "next/navigation";
import { useState, type FormEvent } from "react";
import { BackLink } from "@/components/BackLink";
import { Button } from "@/components/Button";
import { MoneyNote } from "@/components/game/Editors";
import s from "@/components/game/game.module.css";
import { TextField } from "@/components/TextField";
import { createGameRoom, shareGame } from "@/lib/api";
import { attempt } from "@/lib/community";
import { firstNickname, GAME_TYPES, GAMES, getSolo, isMoney, isUsable, keepNickname, NAME_LENGTH, PASS, roomPath } from "@/lib/game";
import { useMe } from "@/lib/me";
import { toast } from "@/lib/toast";

const ROOM_NAME_LENGTH = 20;

/** 같이 하는 방 만들기. chat이 있으면 그 채팅방에서 열어 만들자마자 보낸다 */
export default function NewGameRoomPage() {
  const params = useSearchParams(), chat = params.get("chat"), game = GAME_TYPES.find((it) => it === params.get("game")) ?? "LUNCH", me = useMe(), router = useRouter();
  const [name, setName] = useState("점심 뭐 먹지"), [nickname, setNickname] = useState(() => firstNickname(me.name)), [busy, setBusy] = useState(false);
  const ready = [name, nickname].every((it) => it.trim() && !isMoney(it));
  async function create(e: FormEvent) {
    e.preventDefault();
    // 혼자 하던 것을 이어서 한다. 룰렛에서 왔을 때만 적은 항목으로 돌리고, 나머지는 방에 있는 사람으로 돌린다
    const { lunch, ladder, wheel } = getSolo(), clean = (texts: string[]) => texts.map((it) => it.trim());
    const items = isUsable(wheel.items.map((it) => it.name)) ? wheel.items.map((it) => ({ ...it, name: it.name.trim() })) : [];
    const outcomes = clean(ladder.outcomes).map((it) => (it && !isMoney(it) ? it : PASS));
    setBusy(true);
    const made = await attempt(async () => {
      const { id } = await createGameRoom({ name: name.trim(), nickname: nickname.trim(), game, setup: { lunch, ladder: { outcomes }, wheel: { people: game !== "WHEEL" || !items.length, items } } });
      keepNickname(nickname.trim());
      // 방은 만들었으니 보내지 못해도 방으로 간다
      if (chat && await attempt(() => shareGame(id, { chatRoomId: chat, clientMessageId: crypto.randomUUID() }))) toast("채팅방에 미니게임을 열었어요");
      else if (!chat) toast("방을 만들었어요");
      router.replace(roomPath(id));
    });
    if (!made) setBusy(false);
  }
  return (
    <div className={`${s.page} ${s.make}`}>
      <div className={s.head}><BackLink className={s.back} home={GAMES} label="같이 하기" /></div>
      <h1 className={s.title}>방을 만들까요?</h1>
      <p className={s.hint}>모두의 화면에 같은 결과가 동시에 보여요. 결과는 서버가 정해서 방을 만든 사람도 미리 볼 수 없어요.</p>
      <form onSubmit={(e) => void create(e)}>
        <TextField label="방 이름" required maxLength={ROOM_NAME_LENGTH} autoComplete="off" value={name} onChange={(e) => setName(e.target.value)} />
        <TextField label="방에서 쓸 이름" required maxLength={NAME_LENGTH} autoComplete="off" value={nickname} onChange={(e) => setNickname(e.target.value)} />
        <p className={s.hint}>로그인하지 않은 사람도 링크로 구경할 수 있어요. 구경하는 사람에게는 방에서 쓰는 이름만 보여요.</p>
        <MoneyNote texts={[name, nickname]} />
        <div className={s.dock}><Button type="submit" variant="main" disabled={busy || !ready}>방 만들기</Button></div>
      </form>
    </div>
  );
}
