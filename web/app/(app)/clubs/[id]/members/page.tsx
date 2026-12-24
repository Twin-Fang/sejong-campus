"use client";

import { useRouter } from "next/navigation";
import { use, useState } from "react";
import { BackLink } from "@/components/BackLink";
import { Button } from "@/components/Button";
import c from "@/components/community/community.module.css";
import { Dialog } from "@/components/Dialog";
import { Face } from "@/components/Face";
import m from "@/components/market/market.module.css";
import { LoadFailed } from "@/components/state/AppStates";
import { addClubMembers, getClubMembers, removeClubMember, type ClubMemberAdded, type ClubPerson } from "@/lib/api";
import { addedLines, studentIdsOf } from "@/lib/club";
import { attempt } from "@/lib/community";
import { toast } from "@/lib/toast";
import s from "../../clubs.module.css";
import { ClubRowsSkeleton } from "../../ClubSkeleton";
import { useMemberPage } from "../../useMemberPage";

function Person({ person, onRemove }: { person: ClubPerson; onRemove?: () => void }) {
  return (
    <li>
      <div className={s.club}><Face code={person.avatar} size={40} /><span><strong>{person.name}</strong><small>{[person.role, person.studentId, person.mine ? "나" : ""].filter(Boolean).join(" · ")}</small></span></div>
      {onRemove ? <Button onClick={onRemove} aria-label={`${person.name} 님을 부원에서 빼기`}>빼기</Button> : null}
    </li>
  );
}

export default function ClubMembersPage({ params }: { params: Promise<{ id: string }> }) {
  const { id } = use(params), router = useRouter(), { found, error, busy, run } = useMemberPage(id, getClubMembers);
  const [text, setText] = useState(""), [result, setResult] = useState<ClubMemberAdded | null>(null);
  /** 빼려는 부원. "me"면 스스로 빠진다 */
  const [removing, setRemoving] = useState<ClubPerson | "me" | null>(null), [leaving, setLeaving] = useState(false);
  if (error) return <LoadFailed title="부원 명단을 불러오지 못했어요" desc={error} />;
  if (!found) return <ClubRowsSkeleton />;
  const { data: { managers, members }, managed, joined } = found, studentIds = studentIdsOf(text), close = () => setRemoving(null);
  async function add(e: React.FormEvent) {
    e.preventDefault();
    if (await run(async () => setResult(await addClubMembers(id, studentIds)))) setText("");
  }
  async function remove() {
    if (removing === "me") {
      setLeaving(true);
      if (await attempt(() => removeClubMember(id, "me"))) { toast("부원에서 빠졌어요"); router.replace(`/clubs/${id}`); }
      setLeaving(false);
    } else if (removing && await run(() => removeClubMember(id, removing.id))) toast("부원에서 뺐어요");
    close();
  }
  return (
    <div className={s.page}>
      <BackLink className={`${c.back} hit`} />
      <h1>부원</h1>
      {managed ? (
        <form className={s.section} onSubmit={(e) => void add(e)}>
          <h2>부원 넣기</h2>
          <p className={s.note} style={{ marginBottom: 12 }}>여러 명이면 학번을 줄을 바꾸거나 쉼표로 나눠 붙여 넣어 보세요.</p>
          <label className={m.area}>학번<textarea rows={3} inputMode="text" autoComplete="off" value={text} onChange={(e) => setText(e.target.value)} /></label>
          <div className={s.acts}><Button type="submit" variant="main" disabled={busy || !studentIds.length}>{studentIds.length > 1 ? `${studentIds.length}명 부원으로 넣기` : "부원으로 넣기"}</Button></div>
          <div role="status">{result ? <div className={m.tip}>{addedLines(result).map((it) => <div key={it} style={{ overflowWrap: "anywhere" }}>{it}</div>)}</div> : null}</div>
        </form>
      ) : null}
      <section className={s.section}>
        <h2>운영진 <small>{managers.length}</small></h2>
        <ul className={s.rows}>{managers.map((it) => <Person key={it.id} person={it} />)}</ul>
      </section>
      <section className={s.section}>
        <h2>부원 <small>{members.length}</small></h2>
        {members.length ? <ul className={s.rows}>{members.map((it) => <Person key={it.id} person={it} onRemove={managed ? () => setRemoving(it) : undefined} />)}</ul>
          : <p className={s.note}>부원을 넣으면 여기에 보여요.</p>}
        {joined ? <div className={s.acts}><Button onClick={() => setRemoving("me")}>동아리에서 빠지기</Button></div> : null}
      </section>
      <Dialog open={!!removing} onClose={close} title={removing === "me" ? "동아리에서 빠질까요?" : `${removing?.name ?? ""} 님을 부원에서 뺄까요?`}
        actions={<><Button onClick={close}>닫기</Button><Button variant="danger" disabled={busy || leaving} onClick={() => void remove()}>{removing === "me" ? "빠지기" : "빼기"}</Button></>}>
        {managed && removing === "me" ? "부원 명단에서만 빠지고 운영진은 그대로예요." : "이 동아리의 채팅방에서도 모두 나가요. 운영진이 다시 넣을 수 있어요."}
      </Dialog>
    </div>
  );
}
