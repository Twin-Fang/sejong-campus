"use client";

import { useParams, useRouter } from "next/navigation";
import { useCallback, useState, type FormEvent } from "react";
import { BackLink } from "@/components/BackLink";
import { Button } from "@/components/Button";
import s from "@/components/quiz/quiz.module.css";
import { LoadFailed, Missing } from "@/components/state/AppStates";
import { TextField } from "@/components/TextField";
import { ApiError, createQuizRoom, getQuiz, type Quiz } from "@/lib/api";
import { attempt } from "@/lib/community";
import { firstNickname, keepNickname } from "@/lib/game";
import { useMe } from "@/lib/me";
import { NICKNAME_LENGTH, quizRoomPath, QUIZZES, ROOM_NAME_LENGTH } from "@/lib/quiz";
import { useLoad } from "@/lib/useLoad";

const RULES = [{ nicknameAllowed: false, title: "실명만", about: "학교에 등록된 이름으로 보여요. 강의에서 쓰기 좋아요." }, { nicknameAllowed: true, title: "별명도 가능", about: "들어올 때 실명이나 별명을 골라요." }];

/** 방 열기 설정 */
export default function OpenQuizRoomPage() {
  const { id } = useParams<{ id: string }>(), { value, error, failure } = useLoad(useCallback(() => getQuiz(id), [id]));
  if (failure instanceof ApiError && [400, 404].includes(failure.status)) return <Missing title="퀴즈를 찾지 못했어요" />;
  if (error) return <LoadFailed title="퀴즈를 불러오지 못했어요" desc={error} />;
  return value ? <Settings quiz={value} /> : null;
}

function Settings({ quiz: { id, title, questions } }: { quiz: Quiz }) {
  const router = useRouter(), me = useMe(), [name, setName] = useState(title.slice(0, ROOM_NAME_LENGTH)), [nicknameAllowed, setNicknameAllowed] = useState(false), [hostPlays, setHostPlays] = useState(false);
  const [nickname, setNickname] = useState(() => firstNickname(me.name, NICKNAME_LENGTH)), [busy, setBusy] = useState(false), named = hostPlays && nicknameAllowed;
  async function open(e: FormEvent) {
    e.preventDefault();
    setBusy(true);
    const opened = await attempt(async () => {
      const room = await createQuizRoom(id, { name: name.trim(), nicknameAllowed, hostPlays, nickname: named ? nickname.trim() : null });
      if (named) keepNickname(nickname.trim());
      router.replace(quizRoomPath(room.id));
    });
    if (!opened) setBusy(false);
  }
  return (
    <div className={`${s.page} ${s.docked} ${s.narrow}`} data-own-bar="">
      <BackLink className={s.back} home={QUIZZES} label="퀴즈" />
      <h1 className={s.title}>방 열기</h1>
      <p className={s.sub}>{title} · {questions.length}문제</p>
      <form className={s.settings} onSubmit={(e) => void open(e)}>
        <TextField label="방 이름" maxLength={ROOM_NAME_LENGTH} autoComplete="off" value={name} onChange={(e) => setName(e.target.value)} />
        <fieldset><legend>어떤 이름으로 함께할까요?</legend>{RULES.map((it) => <label key={it.title} className={s.rule}><input type="radio" name="rule" checked={nicknameAllowed === it.nicknameAllowed} onChange={() => setNicknameAllowed(it.nicknameAllowed)} /><span>{it.title}<small>{it.about}</small></span></label>)}</fieldset>
        <label className={s.rule}><span>나도 풀기<small>{hostPlays ? "문제를 함께 풀고 순위에도 나와요" : "진행만 해요. 큰 화면에 띄우기 좋아요"}</small></span><input type="checkbox" role="switch" checked={hostPlays} onChange={(e) => setHostPlays(e.target.checked)} /></label>
        {named ? <TextField label="방에서 쓸 이름" maxLength={NICKNAME_LENGTH} autoComplete="off" value={nickname} onChange={(e) => setNickname(e.target.value)} /> : null}
        {hostPlays ? <p className={s.note}>내 답이 화면에 보여요. 큰 화면에 띄울 때는 진행만 하는 게 좋아요.</p> : null}
        <p className={s.note}>사람이 들어온 뒤에는 이 설정을 그대로 써요.</p>
        <div className={s.dock}><Button type="submit" variant="main" disabled={busy || !name.trim() || (named && !nickname.trim())}>방 열기</Button></div>
      </form>
    </div>
  );
}
