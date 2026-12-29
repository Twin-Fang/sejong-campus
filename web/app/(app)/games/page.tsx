"use client";

import Link from "next/link";
import { useRouter } from "next/navigation";
import { useState } from "react";
import { CodeSheet } from "@/components/game/CodeSheet";
import { Figure } from "@/components/game/Figure";
import s from "@/components/game/game.module.css";
import { SoundButton } from "@/components/game/SoundButton";
import { Icon } from "@/components/Icon";
import { findGameRoom, getGames } from "@/lib/api";
import { GAME_INFO, GAME_TYPES, GAMES, roomPath } from "@/lib/game";
import { useMaybeMe } from "@/lib/me";
import { useLoad } from "@/lib/useLoad";

/** 미니게임 첫 화면. 켜져 있는지 받지 못해도 혼자 하는 게임은 할 수 있어 그대로 보인다 */
export default function GamesPage() {
  const router = useRouter(), me = useMaybeMe(), { value: games } = useLoad(getGames), [entering, setEntering] = useState(false);
  return (
    <div className={s.page}>
      <div className={s.head}><div><h1>미니게임</h1><p>혼자서도, 같이도 할 수 있어요</p></div><SoundButton /></div>
      <ul className={s.games}>
        {GAME_TYPES.map((game) => {
          const { name, about, path } = GAME_INFO[game], face = (text: string) => <><Figure game={game} /><b>{name}</b><small>{text}</small></>;
          return <li key={game}>{games?.some((it) => it.game === game && !it.enabled) ? <div data-game={game} data-off="">{face("잠시 쉬고 있어요. 다시 열리면 할 수 있어요")}</div> : <Link href={path} data-game={game}>{face(about)}</Link>}</li>;
        })}
      </ul>
      <Link href={`${GAMES}/new`} className={s.row}><Icon name="people" /><span>같이 하기<small>방을 만들면 모두에게 같은 결과가 보여요</small></span><Icon name="next" size={20} /></Link>
      {me ? <button type="button" className={s.row} onClick={() => setEntering(true)}><Icon name="link" /><span>방 코드로 들어가기</span><Icon name="next" size={20} /></button>
        : <Link href="/login" className={s.row}><Icon name="link" /><span>방 코드로 들어가기<small>로그인하면 코드로 들어갈 수 있어요</small></span><Icon name="next" size={20} /></Link>}
      {entering ? <CodeSheet title="방 코드로 들어가기" desc="방을 만든 사람의 화면에 코드가 있어요." enter={async (code) => router.push(roomPath((await findGameRoom(code)).id))} onClose={() => setEntering(false)} /> : null}
    </div>
  );
}
