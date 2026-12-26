"use client";

import { use, useState } from "react";
import { BackLink } from "@/components/BackLink";
import { Button } from "@/components/Button";
import c from "@/components/community/community.module.css";
import { Sheet } from "@/components/community/Sheet";
import m from "@/components/market/market.module.css";
import { TextField } from "@/components/TextField";
import ui from "@/components/ui.module.css";
import { addClubMembers, clubApi, removeClubMember, type ClubMemberAdded, type ClubRosterEntry } from "@/lib/api";
import { addedLines, confirmLabel, GRADE_LABELS, phoneWords, rosterCount, rosterWaiting, seoulToday, studentIdsOf, TRACKS } from "@/lib/club";
import { searchMatcher } from "@/lib/searchText";
import { toast } from "@/lib/toast";
import s from "../../../clubs.module.css";
import { ClubFailed } from "../../../ClubFailed";
import { ClubRowsSkeleton } from "../../../ClubSkeleton";
import { useConfirm } from "../../../useConfirm";
import { useMemberPage } from "../../../useMemberPage";
import { JoinRequests } from "./JoinRequests";

type Run = (action: () => Promise<unknown>) => Promise<boolean>;

/** 한 사람: 계열과 학과를 고치고, 고칠 점을 끝내고, 부원에서 뺀다 */
function EntrySheet({ clubId, entry, busy, run, onClose }: { clubId: string; entry: ClubRosterEntry; busy: boolean; run: Run; onClose: () => void }) {
  const [track, setTrack] = useState(entry.track ?? ""), [department, setDepartment] = useState(entry.department ?? ""), [removing, setRemoving] = useState(false);
  async function act(action: () => Promise<unknown>, done: string) {
    if (await run(action)) { toast(done); onClose(); }
  }
  if (removing) {
    return <Sheet key="remove" title={`${entry.name} 님을 부원에서 뺄까요?`} desc="이 동아리의 채팅방에서도 모두 나가요. 행사에 낸 신청서와 참가비 기록은 남아요. 운영진이 다시 넣을 수 있어요." onClose={onClose}
      action={<Button variant="danger" disabled={busy} onClick={() => void act(() => removeClubMember(clubId, entry.id), "부원에서 뺐어요")}>빼기</Button>} />;
  }
  const changed = track.trim() !== (entry.track ?? "") || department.trim() !== (entry.department ?? "");
  return (
    <Sheet title={entry.name} desc={[entry.studentId, entry.phone, entry.grade && GRADE_LABELS[entry.grade], entry.enrollmentStatus].filter(Boolean).join(" · ")} onClose={onClose}
      action={<Button variant="danger" disabled={busy || !changed || !track.trim()} onClick={() => void act(() => clubApi.editRoster(clubId, entry.id, { track: track.trim(), department: department.trim() || null }), "명부를 고쳤어요")}>저장하기</Button>}
      form={(
        <div className={m.form}>
          {entry.correction ? <><p className={m.tip}><strong>본인이 보낸 고칠 점</strong><br />{entry.correction}</p><div className={s.acts}><Button disabled={busy} onClick={() => void act(() => clubApi.resolveCorrection(clubId, entry.id), "고칠 점을 끝냈어요")}>고칠 점 끝내기</Button></div></> : null}
          <TextField label="계열" list="club-tracks" maxLength={50} autoComplete="off" value={track} onChange={(e) => setTrack(e.target.value)} />
          <datalist id="club-tracks">{TRACKS.map((it) => <option key={it} value={it} />)}</datalist>
          <TextField label="학과 (없어도 돼요)" maxLength={50} autoComplete="off" value={department} onChange={(e) => setDepartment(e.target.value)} />
          <p className={s.note}>고치면 본인이 다시 확인해야 해요.</p>
          <div className={s.acts}>
            {entry.edited ? <Button disabled={busy} onClick={() => void act(() => clubApi.resetRoster(clubId, entry.id), "학교 정보로 되돌렸어요")}>학교 정보로 되돌리기</Button> : null}
            {entry.grade ? null : <Button onClick={() => setRemoving(true)}>부원에서 빼기</Button>}
          </div>
        </div>
      )} />
  );
}

/** 넓은 화면에서는 표, 좁으면 목록이다 */
const Entries = ({ entries, onOpen }: { entries: ClubRosterEntry[]; onOpen: (entry: ClubRosterEntry) => void }) => (
  <table className={s.table}>
    <thead><tr><th scope="col">이름</th><th scope="col">학번</th><th scope="col">계열</th><th scope="col">학과</th><th scope="col">전화번호</th><th scope="col">확인 여부</th><th scope="col">고칠 점</th></tr></thead>
    <tbody>
      {entries.map((it) => (
        <tr key={it.id}>
          <td><button type="button" onClick={() => onOpen(it)}>{it.name}</button></td>
          <td>{it.studentId}</td><td>{it.track}</td><td>{it.department}</td><td>{it.phone}</td>
          <td>{confirmLabel(it)}</td>
          <td className={s.hot}>{it.correction}</td>
        </tr>
      ))}
    </tbody>
  </table>
);

function AddMembers({ clubId, busy, run }: { clubId: string; busy: boolean; run: Run }) {
  const [text, setText] = useState(""), [result, setResult] = useState<ClubMemberAdded | null>(null), studentIds = studentIdsOf(text);
  async function add(e: React.FormEvent) {
    e.preventDefault();
    if (await run(async () => setResult(await addClubMembers(clubId, studentIds)))) setText("");
  }
  return (
    <form className={s.section} onSubmit={(e) => void add(e)}>
      <h2>학번으로 부원 넣기</h2>
      <p className={s.note} style={{ marginBottom: 12 }}>여러 명이면 학번을 줄을 바꾸거나 쉼표로 나눠 붙여 넣어 보세요. 승인 없이 바로 부원이 돼요.</p>
      <label className={m.area}>학번<textarea rows={3} autoComplete="off" value={text} onChange={(e) => setText(e.target.value)} /></label>
      <div className={s.acts}><Button type="submit" disabled={busy || !studentIds.length}>{studentIds.length > 1 ? `${studentIds.length}명 부원으로 넣기` : "부원으로 넣기"}</Button></div>
      <div role="status">{result ? <div className={m.tip}>{addedLines(result).map((it) => <div key={it} style={{ overflowWrap: "anywhere" }}>{it}</div>)}</div> : null}</div>
    </form>
  );
}

const load = async (clubId: string) => { const [roster, joins] = await Promise.all([clubApi.getRoster(clubId), clubApi.getJoinRequests(clubId)]); return { roster, joins }; };

export default function RosterPage({ params }: { params: Promise<{ id: string }> }) {
  const { id } = use(params), { found, failure, busy, run } = useMemberPage(id, load), { ask, dialog } = useConfirm();
  const [query, setQuery] = useState(""), [opened, setOpened] = useState<ClubRosterEntry | null>(null);
  if (failure) return <ClubFailed failure={failure} what="명부를" />;
  if (!found) return <ClubRowsSkeleton />;
  const { summary, entries, excluded, askedOn } = found.data.roster, matches = searchMatcher(query);
  const shown = entries.filter((it) => matches(it.name, it.studentId, it.track ?? "", it.department ?? "", ...phoneWords(it.phone))).sort((a, b) => Number(!!b.correction) - Number(!!a.correction));
  const waiting = rosterWaiting(found.data.roster), asked = askedOn === seoulToday();
  const askAll = () => ask({ title: `${waiting}명에게 확인을 부탁할까요?`, desc: "아직 확인하지 않은 부원에게 알림을 보내요. 하루에 한 번 보낼 수 있어요.", label: "보내기", run: () => run(async () => { const { asked: count } = await clubApi.askRoster(id); toast(`${count}명에게 확인을 부탁했어요`); }) });
  return (
    <div className={`${s.page} ${s.wide}`}>
      <BackLink className={`${c.back} hit`} home={`/clubs/${id}/manage`} />
      <h1>부원과 명부</h1>
      <JoinRequests clubId={id} data={found.data.joins} leader={found.grade !== "STAFF"} busy={busy} run={run} />
      <section className={s.section}>
        <h2>부원</h2>
        <p className={s.note}>{rosterCount(summary)}<br />전화번호와 재학 상태는 본인이 확인한 뒤에 보여요.</p>
        <div className={s.acts}>
          {waiting ? <Button disabled={busy || asked} onClick={askAll}>{asked ? "오늘 확인을 부탁했어요" : "확인 부탁하기"}</Button> : null}
          <a href={clubApi.rosterFileUrl(id)} download className={ui.btn}>파일로 내려받기</a>
        </div>
        <div className={c.search}><input type="search" aria-label="부원 검색" placeholder="이름, 학번, 학과, 전화번호" value={query} onChange={(e) => setQuery(e.target.value)} /></div>
        {shown.length ? <Entries entries={shown} onOpen={setOpened} /> : <p className={s.quiet}>{entries.length ? "맞는 부원을 찾지 못했어요. 다른 낱말로 검색해 보세요." : "부원을 넣으면 여기에 보여요."}</p>}
        {excluded.length ? (
          <details className={s.past}>
            <summary>휴학, 졸업, 수료한 사람 {excluded.length}명<small>내려받는 명부에는 넣지 않아요</small></summary>
            <Entries entries={excluded} onOpen={setOpened} />
          </details>
        ) : null}
      </section>
      <AddMembers clubId={id} busy={busy} run={run} />
      {opened ? <EntrySheet clubId={id} entry={opened} busy={busy} run={run} onClose={() => setOpened(null)} /> : null}
      {dialog}
    </div>
  );
}
