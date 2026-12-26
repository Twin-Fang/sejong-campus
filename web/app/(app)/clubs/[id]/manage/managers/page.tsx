"use client";

import { useRouter } from "next/navigation";
import { use, useState } from "react";
import { BackLink } from "@/components/BackLink";
import { Button } from "@/components/Button";
import c from "@/components/community/community.module.css";
import { Sheet } from "@/components/community/Sheet";
import { Face } from "@/components/Face";
import { TextField } from "@/components/TextField";
import { clubApi, getClubMembers, removeClubManager, type ClubGrade, type ClubPerson } from "@/lib/api";
import { GRADE_LABELS } from "@/lib/club";
import { attempt } from "@/lib/community";
import { searchMatcher } from "@/lib/searchText";
import { toast } from "@/lib/toast";
import s from "../../../clubs.module.css";
import { ClubFailed } from "../../../ClubFailed";
import { ClubRowsSkeleton } from "../../../ClubSkeleton";
import { useConfirm } from "../../../useConfirm";
import { useMemberPage } from "../../../useMemberPage";
import { ManagedClub } from "../ManagedClub";

const ABOUT: Record<ClubGrade, string> = { PRESIDENT: "모든 일을 할 수 있어요", VICE_PRESIDENT: "운영진을 정하고 뺄 수 있어요", STAFF: "명부, 공지, 행사, 투표, 모집을 관리해요" };

/** 운영진으로 정할 부원을 찾는다 */
function PickSheet({ people, onPick, onClose }: { people: ClubPerson[]; onPick: (person: ClubPerson) => void; onClose: () => void }) {
  const [query, setQuery] = useState(""), matches = searchMatcher(query), shown = people.filter((it) => matches(it.name, it.studentId ?? ""));
  return (
    <Sheet title="누구를 운영진으로 정할까요?" onClose={onClose} form={<div className={c.search}><input type="search" aria-label="부원 검색" placeholder="이름이나 학번" value={query} onChange={(e) => setQuery(e.target.value)} /></div>}>
      {shown.length ? shown.map((it) => <button key={it.id} type="button" onClick={() => onPick(it)}><span>{it.name}<small>{it.studentId}</small></span></button>) : <p className={s.note}>{people.length ? "맞는 부원을 찾지 못했어요. 다른 낱말로 검색해 보세요." : "부원을 먼저 넣으면 운영진으로 정할 수 있어요."}</p>}
    </Sheet>
  );
}

/** 권한과 직책을 정한다. 부회장은 운영진까지만 정할 수 있다 */
function GradeSheet({ person, mine, busy, onSave, onClose }: { person: ClubPerson; mine: ClubGrade; busy: boolean; onSave: (body: { grade: ClubGrade; role: string }) => void; onClose: () => void }) {
  const [grade, setGrade] = useState<ClubGrade>(person.grade ?? "STAFF"), named = person.role && person.role !== GRADE_LABELS[person.grade!];
  const [role, setRole] = useState(named ? person.role! : ""), grades: ClubGrade[] = person.grade === "PRESIDENT" ? ["PRESIDENT"] : mine === "PRESIDENT" ? ["VICE_PRESIDENT", "STAFF"] : ["STAFF"];
  return (
    <Sheet title={person.name} onClose={onClose} action={<Button variant="danger" disabled={busy} onClick={() => onSave({ grade, role: role.trim() || GRADE_LABELS[grade] })}>{person.grade ? "저장하기" : "운영진으로 정하기"}</Button>}
      form={(
        <>
          <fieldset className={s.options} style={{ marginBottom: 16 }}>
            <legend>무엇을 맡겨요?</legend>
            {grades.map((it) => <label key={it} className={s.option}><input type="radio" name="grade" checked={grade === it} onChange={() => setGrade(it)} /><span>{GRADE_LABELS[it]}<small>{ABOUT[it]}</small></span></label>)}
          </fieldset>
          <TextField label="직책 이름 (없어도 돼요)" placeholder="총무" maxLength={20} autoComplete="off" value={role} onChange={(e) => setRole(e.target.value)} />
        </>
      )} />
  );
}

function Managers({ clubId }: { clubId: string }) {
  const router = useRouter(), { found, failure, busy, run } = useMemberPage(clubId, getClubMembers), { ask, dialog } = useConfirm();
  const [picking, setPicking] = useState(false), [editing, setEditing] = useState<ClubPerson | null>(null);
  if (failure) return <ClubFailed failure={failure} what="운영진을" />;
  if (!found) return <ClubRowsSkeleton />;
  const { data: { managers, members }, grade: mine } = found, leader = mine === "PRESIDENT" || mine === "VICE_PRESIDENT";
  const canEdit = (it: ClubPerson) => mine === "PRESIDENT" || (mine === "VICE_PRESIDENT" && it.grade === "STAFF");
  async function save(person: ClubPerson, body: { grade: ClubGrade; role: string }) {
    if (await run(() => clubApi.changeManager(clubId, person.id, body))) { setEditing(null); toast(person.grade ? "저장했어요" : "운영진으로 정했어요"); }
  }
  const remove = ({ id, name }: ClubPerson) => ask({ title: `${name} 님을 운영진에서 뺄까요?`, desc: "부원이면 부원으로 남아요. 부원이 아니면 동아리에서 나가요.", label: "빼기", run: async () => { if (await run(() => removeClubManager(clubId, id))) toast("운영진에서 뺐어요"); } });
  const handOver = ({ id, name }: ClubPerson) => ask({ title: `${name} 님에게 회장을 넘길까요?`, desc: "넘기면 나는 운영진이 돼요. 다시 맡으려면 새 회장이 넘겨 줘야 해요.", label: "넘기기", run: async () => { if (await run(() => clubApi.changeManager(clubId, id, { grade: "PRESIDENT", role: GRADE_LABELS.PRESIDENT }))) toast("회장을 넘겼어요"); } });
  const resign = () => ask({ title: "운영진을 그만둘까요?", desc: "부원이면 부원으로 남아요. 부원이 아니면 동아리에서 나가요.", label: "그만두기", run: () => attempt(async () => { await removeClubManager(clubId, "me"); toast("운영진을 그만뒀어요"); router.replace(`/clubs/${clubId}`); }) });
  return (
    <div className={s.page}>
      <BackLink className={`${c.back} hit`} home={`/clubs/${clubId}/manage`} />
      <h1>운영진</h1>
      <ul className={s.rows}>
        {managers.map((it) => (
          <li key={it.id}>
            <div className={s.post}>
              <div className={s.club} style={{ padding: 0 }}><Face code={it.avatar} size={40} /><span><strong>{it.name}</strong><small>{[GRADE_LABELS[it.grade!], it.role !== GRADE_LABELS[it.grade!] && it.role, it.studentId, it.mine && "나"].filter(Boolean).join(" · ")}</small></span></div>
              {canEdit(it) ? (
                <div className={s.acts} style={{ marginBottom: 0 }}>
                  <Button onClick={() => setEditing(it)}>{it.mine || mine !== "PRESIDENT" ? "직책 바꾸기" : "권한 바꾸기"}</Button>
                  {it.mine ? null : <>{mine === "PRESIDENT" ? <Button onClick={() => handOver(it)}>회장 넘기기</Button> : null}<Button onClick={() => remove(it)}>빼기</Button></>}
                </div>
              ) : null}
            </div>
          </li>
        ))}
      </ul>
      <div className={s.acts}>
        {leader ? <Button onClick={() => setPicking(true)}>운영진 정하기</Button> : null}
        {mine === "PRESIDENT" ? null : <Button onClick={resign}>운영진 그만두기</Button>}
      </div>
      {mine === "PRESIDENT" ? <p className={s.note}>회장을 넘기면 운영진을 그만둘 수 있어요.</p> : null}
      {/* 운영진이면서 부원인 사람은 양쪽에 모두 있고, 줄은 달라도 이름과 학번이 같다 */}
      {picking ? <PickSheet people={members.filter((it) => !managers.some((manager) => manager.studentId === it.studentId))} onPick={(person) => { setPicking(false); setEditing(person); }} onClose={() => setPicking(false)} /> : null}
      {editing && mine ? <GradeSheet person={editing} mine={mine} busy={busy} onSave={(body) => void save(editing, body)} onClose={() => setEditing(null)} /> : null}
      {dialog}
    </div>
  );
}

export default function ManagersPage({ params }: { params: Promise<{ id: string }> }) {
  const { id } = use(params);
  return <ManagedClub id={id} waiting={<ClubRowsSkeleton />}>{() => <Managers clubId={id} />}</ManagedClub>;
}
