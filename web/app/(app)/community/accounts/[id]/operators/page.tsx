"use client";

import Link from "next/link";
import { useRouter } from "next/navigation";
import { use, useCallback, useState } from "react";
import { useConfirm } from "@/app/(app)/clubs/useConfirm";
import { Avatar } from "@/components/Avatar";
import { BackLink } from "@/components/BackLink";
import { Button } from "@/components/Button";
import c from "@/components/community/community.module.css";
import { Sheet } from "@/components/community/Sheet";
import { Icon } from "@/components/Icon";
import { OfficialGate } from "@/components/official/OfficialGate";
import s from "@/components/official/official.module.css";
import { SectionFailed } from "@/components/state/AppStates";
import { addOfficialOperator, changeOfficialLeader, findOfficialCandidate, getOfficialOperators, removeOfficialOperator, type AvatarCode, type OfficialOperator, type OfficialProfile } from "@/lib/api";
import { attempt } from "@/lib/community";
import { ACCOUNTS } from "@/lib/official";
import { toast } from "@/lib/toast";
import { useLoad } from "@/lib/useLoad";

type Candidate = { studentId: string; name: string; major: string | null; avatar: AvatarCode; photoUrl: string | null };

/** 학번으로 찾아 이름과 학과를 확인한 뒤에 넣는다 */
function AddSheet({ account, onAdded, onClose }: { account: OfficialProfile; onAdded: () => void; onClose: () => void }) {
  const [studentId, setStudentId] = useState(""), [found, setFound] = useState<Candidate | null>(null), [busy, setBusy] = useState(false);
  async function find(e: React.FormEvent) {
    e.preventDefault();
    if (!studentId.trim() || busy) return;
    setBusy(true);
    await attempt(async () => setFound({ studentId: studentId.trim(), ...await findOfficialCandidate(account.id, studentId.trim()) }));
    setBusy(false);
  }
  async function add() {
    setBusy(true);
    if (await attempt(() => addOfficialOperator(account.id, found!.studentId))) { toast(`${found!.name} 님을 넣었어요`); onAdded(); }
    else setBusy(false);
  }
  if (found) return (
    <Sheet key="found" title={`${found.name} 님을 운영자로 넣을까요?`} desc={`${account.name} 이름으로 글과 스토리를 올리고 댓글을 달 수 있어요. 넣으면 바로 운영자가 되고 알림이 가요.`} onClose={onClose}
      form={<div className={s.row}><Avatar code={found.avatar} photo={found.photoUrl} size={48} /><span><b>{found.name}</b><small>{found.major}</small></span></div>} action={<Button variant="danger" disabled={busy} onClick={() => void add()}>운영자로 넣기</Button>} />
  );
  return (
    <Sheet key="find" title="누구를 넣을까요?" onClose={onClose}
      form={<form id="find-operator" className={s.form} onSubmit={find}><label>넣을 학생의 학번<input type="text" inputMode="numeric" autoComplete="off" maxLength={20} value={studentId} onChange={(e) => setStudentId(e.target.value)} /></label></form>}
      action={<Button type="submit" form="find-operator" variant="danger" disabled={!studentId.trim() || busy}>학생 찾기</Button>} />
  );
}

function Operators({ account, reload }: { account: OfficialProfile; reload: () => void }) {
  const router = useRouter(), { id, name, leader } = account, club = account.type === "CLUB";
  const { value, error, retry } = useLoad(useCallback(() => getOfficialOperators(id), [id])), { ask, dialog } = useConfirm();
  const [adding, setAdding] = useState(false), [chosen, setChosen] = useState<OfficialOperator | null>(null);
  const run = async (action: () => Promise<unknown>, done: string, after: () => void) => { if (await attempt(action)) { toast(done); after(); } };
  function askRemove({ memberId, name: who }: OfficialOperator) {
    setChosen(null);
    ask({ title: `${who} 님을 뺄까요?`, desc: "바로 올릴 수 없게 돼요. 지금까지 올린 글은 단체에 남아요.", label: "운영자에서 빼기", run: () => run(() => removeOfficialOperator(id, memberId), `${who} 님을 뺐어요`, retry) });
  }
  function askLeader({ memberId, name: who }: OfficialOperator) {
    setChosen(null);
    ask({ title: `${who} 님에게 대표를 넘길까요?`, desc: "나는 운영자로 남아요. 다시 대표가 되려면 새 대표가 넘겨 줘야 해요.", label: "대표 넘기기", run: () => run(() => changeOfficialLeader(id, memberId), `${who} 님이 대표가 됐어요`, reload) });
  }
  const askQuit = () => ask({ title: "운영자를 그만할까요?", desc: `${name} 이름으로 더 올릴 수 없어요. 올린 글은 단체에 남아요.`, label: "그만하기", run: () => run(() => removeOfficialOperator(id, "me"), "운영자를 그만했어요", () => router.replace(ACCOUNTS)) });
  return (
    <div className={s.list}>
      <BackLink className={`${c.back} hit`} home={`${ACCOUNTS}/${id}`} label={name} />
      {error ? <SectionFailed message={`운영자를 불러오지 못했어요. ${error}`} onRetry={retry} /> : value ? (
        <>
          <h1>{value.length}명이 함께 올리고 있어요</h1>
          <p>{club ? "회장, 부회장, 운영진이 바로 올릴 수 있어요. 동아리 화면에서 역할을 바꾸면 여기도 바뀌어요." : leader ? "운영자를 넣고 뺄 수 있어요. 누가 올렸는지는 같은 단체의 운영자만 알 수 있고 다른 학생에게는 보이지 않아요." : "운영자를 넣고 빼는 일은 대표가 해요."}</p>
          <ul className={s.rows}>
            {value.map((it) => <li key={it.memberId} className={s.row}><Avatar code={it.avatar} photo={it.photoUrl} size={44} /><span><b>{it.name}{it.me ? " (나)" : ""}</b><small>{it.role}</small></span>{leader && !it.me ? <Button aria-label={`${it.name} 님 바꾸기`} onClick={() => setChosen(it)}>바꾸기</Button> : null}</li>)}
            {club ? <li><Link href={`/clubs/${id}`} className={s.row}><Icon name="people" /><span><b>동아리 화면으로 가기</b></span><Icon name="next" size={20} /></Link></li> : null}
            {club || !account.open ? null : <li><Link href={`${ACCOUNTS}/${id}/edit`} className={s.row}><Icon name="pen" /><span><b>로고와 소개 고치기</b></span><Icon name="next" size={20} /></Link></li>}
          </ul>
          {leader ? <div className={s.end}><Button variant="danger" onClick={() => setAdding(true)}>운영자 넣기</Button></div> : null}
          {club || leader ? null : <div className={s.end}><Button onClick={askQuit}>운영자 그만하기</Button></div>}
        </>
      ) : null}
      {adding ? <AddSheet account={account} onClose={() => setAdding(false)} onAdded={() => { setAdding(false); retry(); }} /> : null}
      {chosen ? <Sheet title={`${chosen.name} 님`} onClose={() => setChosen(null)}><button type="button" onClick={() => askLeader(chosen)}><span>대표 넘기기<small>나는 운영자로 남아요</small></span></button><button type="button" onClick={() => askRemove(chosen)}><span>운영자에서 빼기<small>올린 글은 단체에 남아요</small></span></button></Sheet> : null}
      {dialog}
    </div>
  );
}

/** 단체를 맡은 학생. 대표만 바꾼다 */
export default function OperatorsPage({ params }: { params: Promise<{ id: string }> }) {
  const { id } = use(params);
  return <OfficialGate id={id}>{(account, reload) => <Operators account={account} reload={reload} />}</OfficialGate>;
}
