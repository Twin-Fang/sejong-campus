"use client";

import { Button, Paper, SegmentedControl, Table, TextInput } from "@mantine/core";
import { useCallback, useState } from "react";
import { excludeFromStudyRanking, getAdminStudyMembers, getAdminStudySessions, getStudyActions, includeInStudyRanking, removeStudySession, restoreStudySession, type AdminStudyMember, type StudyEndReason } from "@/lib/api";
import { studyTime } from "@/lib/studyTimer";
import { ActionTable } from "../actions/ActionTable";
import { useAct } from "../clubs/useAct";
import { fullTime } from "../members/format";
import s from "../members/members.module.css";
import { PagedList } from "../members/PagedList";
import { ReasonModal } from "../quizzes/parts";
import { useLoad } from "../useLoad";

const Head = ({ names }: { names: string[] }) => <Table.Thead><Table.Tr>{names.map((it) => <Table.Th key={it}>{it}</Table.Th>)}</Table.Tr></Table.Thead>;
const ENDED: Record<StudyEndReason, string> = { STOP: "직접 끝냄", LIMIT: "답이 없어 끝남", LEFT: "앱을 나가서 끝남", ADMIN: "관리자가 끝냄" };
const studentOf = ({ studentId, name }: AdminStudyMember) => `${studentId} ${name}`;

/** 학생 한 명의 공부 기록 */
function Sessions({ member, onChanged }: { member: AdminStudyMember; onChanged: () => void }) {
  const { act, busy } = useAct(), [removing, setRemoving] = useState<string | null>(null);
  const load = useCallback((page: number) => getAdminStudySessions(member.memberId, page), [member.memberId]);
  return (
    <Paper withBorder component="section" className={s.panel}>
      <h2>{studentOf(member)} 학생의 공부 기록</h2>
      <PagedList load={load} unit="건" empty="아직 공부 기록이 없어요">
        {(rows, reload) => {
          const run = async (action: () => Promise<unknown>, done: string) => { if (await act(action, done)) setRemoving(null); reload(); onChanged(); };
          return (
            <>
              <div className={s.scroll}>
                <Table className={s.table} verticalSpacing="sm">
                  <Head names={["시작", "끝", "공부한 시간", "상태", ""]} />
                  <Table.Tbody>
                    {rows.map((it) => (
                      <Table.Tr key={it.id}>
                        <Table.Td>{fullTime(it.startedAt)}</Table.Td><Table.Td>{it.endedAt ? fullTime(it.endedAt) : "–"}</Table.Td><Table.Td>{studyTime(it.seconds)}</Table.Td><Table.Td>{it.removedAt ? `${fullTime(it.removedAt)}에 지움` : it.endReason ? ENDED[it.endReason] : "공부 중"}</Table.Td>
                        <Table.Td ta="right">{it.removedAt ? <Button variant="default" size="xs" disabled={busy} onClick={() => void run(() => restoreStudySession(it.id), "기록을 되돌렸어요")}>되돌리기</Button> : <Button variant="default" size="xs" disabled={busy} onClick={() => setRemoving(it.id)}>기록 지우기</Button>}</Table.Td>
                      </Table.Tr>
                    ))}
                  </Table.Tbody>
                </Table>
              </div>
              {removing ? <ReasonModal title="기록을 지울까요?" desc="학생의 기록과 순위에서 빠져요. 공부 중이면 타이머도 끝나요. 언제든 되돌릴 수 있어요." placeholder="예: 타이머를 종일 켜 뒀어요" to="관리자" label="기록 지우기" busy={busy} onSubmit={(reason) => void run(() => removeStudySession(removing, reason), "기록을 지웠어요")} onClose={() => setRemoving(null)} /> : null}
            </>
          );
        }}
      </PagedList>
    </Paper>
  );
}

function Members({ query, excludedOnly, onChanged }: { query: string; excludedOnly: boolean; onChanged: () => void }) {
  const { act, busy } = useAct(), [chosen, setChosen] = useState<AdminStudyMember | null>(null), [excluding, setExcluding] = useState<AdminStudyMember | null>(null);
  const load = useCallback((page: number) => getAdminStudyMembers(query, excludedOnly, page), [query, excludedOnly]);
  return (
    <PagedList load={load} unit="명" empty={query ? "맞는 학생을 찾지 못했어요. 학번이나 이름의 앞부분으로 검색해 보세요." : excludedOnly ? "순위에서 뺀 학생이 없어요" : "학생이 공부 타이머를 쓰면 여기에 보여요"}>
      {(rows, reload) => {
        const changed = () => { reload(); onChanged(); };
        const run = async (action: () => Promise<unknown>, done: string) => { if (await act(action, done)) setExcluding(null); changed(); };
        return (
          <>
            <div className={s.scroll}>
              <Table className={s.table} style={{ minWidth: 960 }} verticalSpacing="sm">
                <Head names={["학생", "학과", ...(excludedOnly ? ["뺀 때", "까닭"] : ["순위", "기록", "공부한 시간", "마지막 시작"]), ""]} />
                <Table.Tbody>
                  {rows.map((it) => (
                    <Table.Tr key={it.memberId}>
                      <Table.Td>{studentOf(it)}</Table.Td><Table.Td>{it.major || "–"}</Table.Td>{excludedOnly ? <><Table.Td>{it.excludedAt ? fullTime(it.excludedAt) : "–"}</Table.Td><Table.Td className={s.text}>{it.excludedReason || "–"}</Table.Td></> : <><Table.Td>{it.excluded ? "뺐어요" : it.joined ? "참여 중" : "참여하지 않음"}</Table.Td><Table.Td>{it.sessionCount}건</Table.Td><Table.Td>{studyTime(it.totalSeconds)}</Table.Td><Table.Td>{it.lastStartedAt ? fullTime(it.lastStartedAt) : "–"}{it.running ? " · 공부 중" : ""}</Table.Td></>}
                      <Table.Td ta="right">
                        <Button variant="default" size="xs" mr="xs" aria-pressed={it.memberId === chosen?.memberId} onClick={() => setChosen(it)}>기록 보기</Button>
                        {it.excluded ? <Button variant="default" size="xs" disabled={busy} onClick={() => void run(() => includeInStudyRanking(it.memberId), "순위에 되돌렸어요")}>순위에 되돌리기</Button> : <Button variant="default" size="xs" disabled={busy} onClick={() => setExcluding(it)}>순위에서 빼기</Button>}
                      </Table.Td>
                    </Table.Tr>
                  ))}
                </Table.Tbody>
              </Table>
            </div>
            {chosen ? <Sessions key={chosen.memberId} member={chosen} onChanged={changed} /> : null}
            {excluding ? <ReasonModal title={`${studentOf(excluding)} 학생을 순위에서 뺄까요?`} desc="다른 학생의 순위에 보이지 않아요. 공부 기록은 그대로 남고, 언제든 되돌릴 수 있어요." placeholder="예: 타이머를 종일 켜 뒀어요" to="관리자" label="순위에서 빼기" busy={busy} onSubmit={(reason) => void run(() => excludeFromStudyRanking(excluding.memberId, reason), "순위에서 뺐어요")} onClose={() => setExcluding(null)} /> : null}
          </>
        );
      }}
    </PagedList>
  );
}

/** 공부 타이머의 기록을 보고 지우거나, 학생을 순위에서 뺀다 */
export default function AdminStudyTimerPage() {
  const [text, setText] = useState(""), [query, setQuery] = useState(""), [excludedOnly, setExcludedOnly] = useState(false), { data, error, reload } = useLoad(getStudyActions);
  return (
    <>
      <Paper withBorder component="section" className={s.panel}>
        <h2>학생</h2>
        <SegmentedControl aria-label="볼 학생" value={excludedOnly ? "excluded" : "all"} onChange={(next) => setExcludedOnly(next === "excluded")} data={[{ value: "all", label: "전체" }, { value: "excluded", label: "순위에서 뺀 학생" }]} />
        <form role="search" className={s.search} onSubmit={(e) => { e.preventDefault(); setQuery(text.trim()); }}><TextInput aria-label="학생 찾기" placeholder="학번이나 이름의 앞부분" value={text} onChange={(e) => setText(e.currentTarget.value)} /><Button type="submit">검색하기</Button></form>
        <Members key={`${excludedOnly}:${query}`} query={query} excludedOnly={excludedOnly} onChanged={() => void reload()} />
      </Paper>
      <Paper withBorder component="section" className={s.panel}>
        <h2>관리 기록</h2>
        {error ? <div role="alert"><p>{error}</p><Button variant="default" onClick={() => void reload()}>다시 시도하기</Button></div> : !data ? <p role="status">불러오고 있어요</p> : data.length ? <ActionTable rows={data} /> : <p className={s.empty}>기록을 지우거나 순위에서 빼면 누가 언제 했는지 남아요</p>}
      </Paper>
    </>
  );
}
