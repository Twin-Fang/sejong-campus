import { Button, Table, Textarea } from "@mantine/core";
import { useCallback, useState } from "react";
import { adminClubApi, type RecruitDecision } from "@/lib/api";
import { applicationCount, decidedCount, DECISION_LABELS, decisionState, recruitPeriod, sendAsk } from "@/lib/club";
import { toast } from "@/lib/toast";
import { fullTime } from "../../members/format";
import s from "../../members/members.module.css";
import { useLoad } from "../../useLoad";
import { useAct } from "../useAct";
import { Interview } from "./Interview";
import { Panel, Waiting, type TabProps } from "./parts";
import { PostTable } from "./PostTable";

const CHOICES: RecruitDecision[] = ["REJECTED", "ACCEPTED"];

/** 지원서 하나. 읽을 때마다 관리자 기록에 남으므로, 바꾼 뒤에 다시 읽지 않고 화면의 값을 고친다 */
function Application({ clubId, postId, id, onBack }: { clubId: string; postId: string; id: string; onBack: () => void }) {
  const { data, setData, error } = useLoad(useCallback(() => adminClubApi.getApplication(clubId, postId, id), [clubId, postId, id])), { busy, act } = useAct(), [typed, setTyped] = useState<string | null>(null);
  if (!data) return <Waiting error={error} onBack={onBack} />;
  const { decision, resultSentAt } = data, memo = typed ?? data.memo ?? "";
  const decide = (next: RecruitDecision | null) => act(async () => { await adminClubApi.decide(clubId, postId, id, next); setData({ ...data, decision: next }); }, next ? `${DECISION_LABELS[next]}으로 정했어요` : "정하기 전으로 되돌렸어요");
  const save = () => act(async () => { await adminClubApi.changeMemo(clubId, postId, id, memo.trim()); setData({ ...data, memo: memo.trim() || null }); setTyped(null); }, "메모를 저장했어요");
  return (
    <>
      <Button variant="default" onClick={onBack}>지원서 목록으로</Button>
      <Panel title={data.name}>
        <p className={s.meta}>{[data.studentId, data.major, data.grade && `${data.grade}학년`, `${fullTime(data.submittedAt)}에 지원했어요`].filter(Boolean).join(" · ")}</p>
        {data.answers?.length ? <ul className={s.list}>{data.answers.map(({ question, values }) => <li key={question.id}><strong>{question.content}</strong><p>{values.join(", ") || "답하지 않았어요"}</p></li>)}</ul> : <p className={s.empty}>질문 없이 받은 지원서예요</p>}
      </Panel>
      <Panel title="결과">
        <p>{resultSentAt ? `${decisionState(data)} · ${fullTime(resultSentAt)}` : data.withdrawn ? "지원을 포기했어요. 결과를 보내지 않아요." : `${decisionState(data)}. 결과를 보내기 전까지 바꿀 수 있고, 지원한 학생에게는 보이지 않아요.`}</p>
        {resultSentAt || data.withdrawn ? null : (
          <div className={s.buttons}>
            {CHOICES.map((it) => <Button key={it} variant={decision === it ? "filled" : "default"} aria-pressed={decision === it} disabled={busy} onClick={() => void decide(it)}>{DECISION_LABELS[it]}</Button>)}
            {decision ? <Button variant="default" disabled={busy} onClick={() => void decide(null)}>되돌리기</Button> : null}
          </div>
        )}
      </Panel>
      <Panel title="메모">
        <form className={s.form} onSubmit={(e) => { e.preventDefault(); void save(); }}>
          <Textarea aria-label="메모" description="운영진과 관리자만 볼 수 있어요" maxLength={1000} autosize minRows={2} value={memo} onChange={(e) => setTyped(e.target.value)} />
          <div><Button type="submit" loading={busy} disabled={memo.trim() === (data.memo ?? "")}>메모 저장하기</Button></div>
        </form>
      </Panel>
    </>
  );
}

function Applications({ clubId, postId, reloadClub, onBack }: { clubId: string; postId: string; reloadClub: () => Promise<void>; onBack: () => void }) {
  const { data, error, reload } = useLoad(useCallback(() => adminClubApi.getApplications(clubId, postId), [clubId, postId])), { busy, act, ask, dialog } = useAct(), [opened, setOpened] = useState<string | null>(null);
  if (!data) return <Waiting error={error} onBack={onBack} />;
  if (opened) return <Application clubId={clubId} postId={postId} id={opened} onBack={() => { setOpened(null); void reload(); }} />;
  const { title, summary, applications } = data;
  // 합격하면 바로 부원이 되므로 동아리도 다시 읽는다
  const send = () => ask({ ...sendAsk(data), label: "보내기", run: () => act(async () => { const { accepted, rejected } = await adminClubApi.sendResults(clubId, postId, ""); await Promise.all([reload(), reloadClub()]); toast(accepted + rejected ? `${decidedCount(accepted, rejected)}에게 결과를 보냈어요` : "이미 모두 보냈어요"); }) });
  return (
    <>
      <Button variant="default" onClick={onBack}>목록으로</Button>
      <h2 style={{ marginTop: 16 }}>{title}</h2>
      <p>{recruitPeriod(data)} · {applicationCount(summary)}</p>
      <p className={s.meta}>지원서를 열거나 내려받으면 관리자 기록에 남아요.</p>
      <div className={s.buttons} style={{ marginBottom: 16 }}>
        {summary.readyAccepted + summary.readyRejected ? <Button disabled={busy} onClick={send}>결과 보내기</Button> : null}
        {summary.total ? <Button component="a" variant="default" href={adminClubApi.applicationsFileUrl(clubId, postId)} download>지원서 내려받기</Button> : null}
      </div>
      {data.process === "DOCUMENT" ? null : <Interview clubId={clubId} data={data} busy={busy} act={async (action, done) => { const ok = await act(action, done); if (ok) await reload(); return ok; }} ask={ask} />}
      {applications.length ? (
        <div className={s.scroll} style={{ marginTop: 16 }}>
          <Table className={s.table} verticalSpacing="sm" horizontalSpacing="lg" withTableBorder>
            <Table.Thead><Table.Tr><Table.Th>이름</Table.Th><Table.Th>학번</Table.Th><Table.Th>학과</Table.Th><Table.Th>학년</Table.Th><Table.Th>지원한 때</Table.Th><Table.Th>메모</Table.Th><Table.Th>결과</Table.Th><Table.Th>처리</Table.Th></Table.Tr></Table.Thead>
            <Table.Tbody>{applications.map((it) => <Table.Tr key={it.id}><Table.Td>{it.name}</Table.Td><Table.Td>{it.studentId}</Table.Td><Table.Td>{it.major ?? "-"}</Table.Td><Table.Td>{it.grade ? `${it.grade}학년` : "-"}</Table.Td><Table.Td>{fullTime(it.submittedAt)}</Table.Td><Table.Td className={it.memo ? s.text : undefined}>{it.memo ?? "-"}</Table.Td><Table.Td>{it.documentPassed && !it.resultSentAt && !it.withdrawn ? "서류 합격 · " : ""}{decisionState(it)}</Table.Td><Table.Td><Button size="compact-md" variant="default" onClick={() => setOpened(it.id)}>지원서 열기</Button></Table.Td></Table.Tr>)}</Table.Tbody>
          </Table>
        </div>
      ) : <p className={s.empty}>지원서가 오면 여기에 보여요</p>}
      {dialog}
    </>
  );
}

/** 모집 글과 지원서 */
export const Recruits = ({ club, reload, item, open }: TabProps) => item
  ? <Applications clubId={club.club.id} postId={item} reloadClub={reload} onBack={() => open(null)} />
  : <PostTable club={club} reload={reload} type="RECRUIT" empty="모집 글을 올리면 여기에 보여요" onApplications={open} />;
