"use client";

import { useRouter } from "next/navigation";
import { useState, type FormEvent } from "react";
import { BackLink } from "@/components/BackLink";
import { Button } from "@/components/Button";
import c from "@/components/community/community.module.css";
import { Face } from "@/components/Face";
import { PeoplePicker } from "@/components/friend/PeoplePicker";
import s from "@/components/friend/friend.module.css";
import { Icon } from "@/components/Icon";
import { TextField } from "@/components/TextField";
import { createTeamChat, type TeamCandidate } from "@/lib/api";
import { CHAT } from "@/lib/chat";
import { attempt } from "@/lib/community";
import { useKept } from "@/lib/kept";
import { useMe } from "@/lib/me";

const MAX_NAME = 30;

/** 팀 채팅방 만들기. 부를 학생을 고르고 이름을 정한다. 아무도 고르지 않으면 만든 뒤에 초대 링크를 보여 준다 */
export default function NewTeamChatPage() {
  const me = useMe(), router = useRouter(), [picked, setPicked] = useKept<TeamCandidate[]>("people", []), [name, setName] = useKept("name", "");
  const [naming, setNaming] = useState(false), [busy, setBusy] = useState(false);
  const next = () => { setNaming(true); scrollTo(0, 0); };
  async function create(e: FormEvent) {
    e.preventDefault();
    if (busy || !name.trim()) return;
    setBusy(true);
    const made = await attempt(async () => {
      const { id } = await createTeamChat(name.trim(), picked.map((it) => it.memberId));
      router.replace(`${CHAT}/${id}${picked.length ? "" : "/invite"}`);
    });
    if (!made) setBusy(false);
  }
  if (!naming) {
    return (
      <div className={`${s.page} ${s.narrow}`}>
        <BackLink className={`${c.back} hit`} home={CHAT} />
        <h1>누구와 함께할까요?</h1>
        <PeoplePicker picked={picked} onChange={setPicked}>
          <Button variant="main" disabled={!picked.length} onClick={next}>{picked.length ? `${picked.length}명 골랐어요 · 다음` : "함께할 학생을 골라 주세요"}</Button>
          <Button variant="link" onClick={() => { setPicked([]); next(); }}>링크로 부를게요</Button>
        </PeoplePicker>
      </div>
    );
  }
  return (
    <form className={`${s.page} ${s.narrow}`} onSubmit={(e) => void create(e)}>
      <button type="button" className={`${c.back} hit`} onClick={() => setNaming(false)}><Icon name="arrow" />이전</button>
      <h1>방 이름을 정해 주세요</h1>
      <p className={s.about}>방에 있는 사람에게 모두 이 이름으로 보여요.</p>
      <ul className={s.chosen} aria-label="함께할 학생"><li><Face code={me.avatar} photo={me.photoUrl} size={56} />나</li>{picked.map((it) => <li key={it.memberId}><Face code={it.avatar} photo={it.photoUrl} size={56} />{it.name}</li>)}</ul>
      <div style={{ marginTop: 24 }}><TextField label="채팅방 이름" placeholder="캡스톤 3조" maxLength={MAX_NAME} autoComplete="off" value={name} onChange={(e) => setName(e.target.value)} /></div>
      <div className={s.dock}><Button type="submit" variant="main" disabled={busy || !name.trim()}>채팅방 만들기</Button></div>
    </form>
  );
}
