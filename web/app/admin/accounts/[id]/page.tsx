"use client";

import { Badge, Button, SimpleGrid, Table, Textarea, TextInput, Select } from "@mantine/core";
import { useParams } from "next/navigation";
import { useCallback, useState } from "react";
import { OfficialLogo } from "@/components/official/OfficialLogo";
import { adminOfficialApi, type AdminOfficial, type OfficialKind } from "@/lib/api";
import { useAdmin } from "../../adminMe";
import { AdminLink as Link } from "../../AdminLink";
import { ActionTable } from "../../actions/ActionTable";
import { refreshPending } from "../../AdminNav";
import { Panel, Waiting } from "../../clubs/[id]/parts";
import { useAct } from "../../clubs/useAct";
import { fullTime } from "../../members/format";
import s from "../../members/members.module.css";
import { FilePick } from "../../promotions/[id]/FilePick";
import { REASONS } from "../../reports/ReportDetail";
import { ReporterLink } from "../../reports/ReporterLink";
import { useLoad } from "../../useLoad";
import { day, KINDS, kindLabel, ROLES, stateOf } from "../labels";
import { Contents } from "./Contents";
import { InputModal, type Asked } from "./InputModal";

type Change = (action: () => Promise<unknown>, done: string) => Promise<boolean>;

function Basics({ account, busy, change }: { account: AdminOfficial; busy: boolean; change: Change }) {
  const { id } = account, club = account.kind === "CLUB", [kind, setKind] = useState(account.kind), [name, setName] = useState(account.name), [introduction, setIntroduction] = useState(account.introduction);
  return (
    <form className={s.form} onSubmit={(e) => { e.preventDefault(); void change(() => adminOfficialApi.update(id, { kind, name: name.trim(), introduction: introduction.trim() }), "고쳤어요"); }}>
      {club ? null : <Select label="종류" allowDeselect={false} data={KINDS} value={kind} onChange={(next) => setKind(next as OfficialKind)} />}
      <TextInput label="이름" required maxLength={30} disabled={club} description={club ? "동아리 이름은 동아리에서 고쳐요" : "이름은 관리자만 바꿔요"} value={name} onChange={(e) => setName(e.target.value)} />
      <Textarea label="소개" rows={3} maxLength={club ? 60 : 150} value={introduction} onChange={(e) => setIntroduction(e.target.value)} />
      <div className={s.buttons}><FilePick label="로고 바꾸기" busy={busy} onPick={async ([file]) => { await change(() => adminOfficialApi.changeLogo(id, file), "로고를 바꿨어요"); }} /><Button type="submit" loading={busy} disabled={!name.trim()}>고치기</Button></div>
    </form>
  );
}

function Account({ account, actions, reload }: { account: AdminOfficial; actions: Awaited<ReturnType<typeof adminOfficialApi.getActions>>; reload: () => Promise<void> }) {
  const { can } = useAdmin();
  const { id, name } = account, club = account.kind === "CLUB", state = stateOf(account), { busy, act, ask, dialog } = useAct(), [asked, setAsked] = useState<Asked | null>(null);
  // 동아리의 학생 소식은 계정과 함께 숨기지만 완전히 지우지는 않는다
  const kept = club ? " 동아리와 동아리의 학생 소식은 지우지 않아요. 학생 소식은 계정을 다시 열면 보여요." : "", news = club ? "" : ", 학생 소식";
  const change: Change = (action, done) => act(async () => { await action(); await reload(); refreshPending(); }, done);
  const student = { label: "학번", maxLength: 20, placeholder: "세종캠퍼스에 가입한 학생의 학번" };
  const leader = account.operators.find((it) => it.role === "LEADER");
  const askLeader = () => setAsked({ ...student, title: "대표를 정할까요?", desc: leader ? `지금 대표 ${leader.name} 님은 운영자로 남아요. 새 대표에게 알려요.` : "대표가 다른 운영자를 넣고 뺄 수 있어요. 새 대표에게 알려요.", action: "대표로 정하기", run: (value) => change(() => adminOfficialApi.changeLeader(id, value), "대표를 정했어요") });
  const askOperator = () => setAsked({ ...student, title: "운영자를 넣을까요?", desc: "바로 단체 이름으로 올릴 수 있고, 넣은 학생에게 알려요.", action: "운영자 넣기", run: (value) => change(() => adminOfficialApi.addOperator(id, value), "운영자를 넣었어요") });
  const askStop = () => setAsked({ title: "계정을 멈출까요?", desc: `프로필, 글, 스토리, 제휴, 댓글, 학생 소식이 학생에게 보이지 않고 아무도 단체 이름으로 올릴 수 없어요. 언제든 다시 열 수 있어요.`, label: "까닭", placeholder: "예: 맡은 학생이 모두 졸업했어요", action: "멈추기", run: (value) => change(() => adminOfficialApi.stop(id, value), "계정을 멈췄어요") });
  const askDelete = () => setAsked({ title: "계정을 지울까요?", desc: `학생 소식까지 바로 학생에게서 사라지고, 90일 뒤에 글, 제휴${news}, 사진을 완전히 지워요. 그 전에는 되돌릴 수 있어요.${kept}`, label: `확인하려면 ${name}을(를) 그대로 적어 주세요`, word: name, action: "지우기", run: () => change(() => adminOfficialApi.remove(id), "계정을 지웠어요. 90일 안에 되돌릴 수 있어요") });
  const askPurge = () => setAsked({ title: "바로 완전히 지울까요?", desc: `글, 스토리, 제휴, 댓글${news}, 사진, 팔로워를 지금 모두 지워요. 되돌릴 수 없어요.${kept} 누가 언제 왜 지웠는지는 관리 기록에 남아요.`, label: "까닭", placeholder: "예: 단체가 지워 달라고 했어요", action: "완전히 지우기", run: (value) => change(() => adminOfficialApi.purge(id, value), "완전히 지웠어요") });
  return (
    <>
      <Link href="/admin/accounts" className={s.back}>공식 계정 목록으로</Link>
      <div className={s.head}>
        <OfficialLogo name={name} url={account.logoUrl} size={52} /><h1>{name}</h1><span>{kindLabel(account.kind)} · 팔로워 {account.followerCount.toLocaleString("ko-KR")}명</span><Badge variant="light" color={state.color}>{state.label}</Badge>
        <div className={s.acts}>
          {account.deletedAt ? (
            <>
              <Button variant="default" disabled={busy} onClick={() => ask({ title: account.purgedAt ? "계정을 다시 열까요?" : "삭제를 되돌릴까요?", desc: account.purgedAt ? `지운 글은 돌아오지 않아요. ${club ? "동아리의 학생 소식은 다시 보여요." : "맡을 학생을 다시 정해 주세요."}` : account.stoppedAt ? "멈춘 계정으로 돌아와요. 다시 열면 학생에게 보여요." : "글과 스토리, 제휴, 댓글, 학생 소식이 다시 보여요.", label: account.purgedAt ? "다시 열기" : "되돌리기", run: () => change(() => adminOfficialApi.restore(id), "계정을 되돌렸어요") })}>{account.purgedAt ? "다시 열기" : "삭제 되돌리기"}</Button>
              {account.purgedAt ? null : <Button variant="default" disabled={busy} onClick={askPurge}>바로 완전히 지우기</Button>}
            </>
          ) : (
            <>
              <Button component={Link} href={`/community/accounts/${id}`} variant="default">학생이 보는 화면</Button>
              {account.stoppedAt ? <Button variant="default" disabled={busy} onClick={() => void change(() => adminOfficialApi.resume(id), "계정을 다시 열었어요")}>다시 열기</Button> : <Button variant="default" disabled={busy} onClick={askStop}>계정 멈추기</Button>}
              <Button variant="default" disabled={busy} onClick={askDelete}>계정 지우기</Button>
            </>
          )}
        </div>
      </div>
      {account.stoppedAt ? <p>{fullTime(account.stoppedAt)}에 멈췄어요. 까닭: {account.stopReason}</p> : null}
      {account.deletedAt ? <p>{fullTime(account.deletedAt)}에 지웠어요. {account.purgedAt ? `${day(account.purgedAt)}에 글과 사진을 완전히 지웠어요. 지난 행사와 신청 기록은 남아 있어요.` : `${day(account.purgesAt!)}까지 보관하고 그 뒤에 완전히 지워요.`}</p> : null}
      {account.reports.length ? (
        <Panel title={`계정 신고 ${account.reports.length}건`}>
          <ul className={s.list}>{account.reports.map((it, i) => <li key={i}><strong>{REASONS[it.reason]}</strong> · {fullTime(it.createdAt)} · 신고한 학생 <ReporterLink reporter={it.reporter} />{it.detail ? <p>{it.detail}</p> : null}</li>)}</ul>
          <div className={s.buttons}><Button loading={busy} onClick={() => void change(() => adminOfficialApi.handleReports(id), "신고를 확인했어요")}>신고 확인하기</Button></div>
        </Panel>
      ) : null}
      <SimpleGrid cols={{ base: 1, lg: 2 }}>
        <Panel title="이름과 소개"><Basics key={`${account.name}${account.introduction}`} account={account} busy={busy} change={change} /></Panel>
        <Panel title="맡은 학생">
          {account.operators.length ? (
            <div className={s.scroll}>
              <Table verticalSpacing="sm" className={s.table}>
                <Table.Thead><Table.Tr><Table.Th>학생</Table.Th><Table.Th>역할</Table.Th>{club ? null : <Table.Th>처리</Table.Th>}</Table.Tr></Table.Thead>
                <Table.Tbody>
                  {account.operators.map((it) => (
                    <Table.Tr key={it.memberId}>
                      <Table.Td><Link href={`/admin/members/${it.memberId}`}>{it.name}</Link><br /><small>{it.studentId}</small></Table.Td><Table.Td>{ROLES[it.role]}</Table.Td>
                      {club ? null : <Table.Td><Button size="compact-md" variant="default" disabled={busy} aria-label={`${it.name} 빼기`} onClick={() => ask({ title: `${it.name} 님을 뺄까요?`, desc: `바로 이 단체의 이름으로 올릴 수 없어요. 올린 글은 단체에 남아요.${it.role === "LEADER" ? " 대표가 없는 단체가 되니 새 대표를 정해 주세요." : ""}`, label: "빼기", run: () => change(() => adminOfficialApi.removeOperator(id, it.memberId), `${it.name} 님을 뺐어요`) })}>빼기</Button></Table.Td>}
                    </Table.Tr>
                  ))}
                </Table.Tbody>
              </Table>
            </div>
          ) : <p className={s.empty}>{club ? "동아리에서 회장을 정하면 여기에 보여요" : "대표를 정하면 단체 이름으로 올릴 수 있어요"}</p>}
          <div className={s.buttons}>{club ? can("CLUB_RUN") ? <Button component={Link} href={`/admin/clubs/${id}?tab=managers`} variant="default">동아리에서 바꾸기</Button> : null : <><Button disabled={busy} onClick={askOperator}>운영자 넣기</Button><Button variant="default" disabled={busy} onClick={askLeader}>{leader ? "대표 바꾸기" : "대표 정하기"}</Button></>}</div>
        </Panel>
      </SimpleGrid>
      <Panel title="올린 것"><Contents key={`${account.deletedAt} ${account.purgedAt}`} id={id} busy={busy} change={change} ask={setAsked} /></Panel>
      <Panel title="관리 기록">{actions.length ? <ActionTable rows={actions} /> : <p className={s.empty}>계정을 바꾸면 여기에 남아요</p>}</Panel>
      {dialog}
      {asked ? <InputModal asked={asked} busy={busy} onClose={() => setAsked(null)} /> : null}
    </>
  );
}

/** 공식 계정 하나. 맡은 학생, 올린 것과 실제로 올린 학생, 신고, 관리 기록을 보고 다룬다 */
export default function AccountPage() {
  const { id } = useParams<{ id: string }>();
  const { data, error, reload } = useLoad(useCallback(() => Promise.all([adminOfficialApi.get(id), adminOfficialApi.getActions(id)]), [id]));
  if (!data) return <Waiting error={error} />;
  const [account, actions] = data;
  return <Account account={account} actions={actions} reload={reload} />;
}
