"use client";

import { Badge, Button, Paper, Tabs } from "@mantine/core";
import { useParams } from "next/navigation";
import { useCallback, type ReactNode } from "react";
import { Avatar } from "@/components/Avatar";
import { adminPhotoUrl, getAdminMember, getAdminQuestions, type AdminMemberNotice } from "@/lib/api";
import { useAdmin } from "../../adminMe";
import { AdminLink as Link } from "../../AdminLink";
import { useLoad } from "../../useLoad";
import { MemberCredit } from "../../credits/MemberCredit";
import { ActivityList } from "../ActivityList";
import { fullTime, SCOPE } from "../format";
import s from "../members.module.css";
import { PagedList } from "../PagedList";
import { QuestionList } from "../QuestionList";
import { SuspensionList } from "../SuspensionList";
import { AcademicPanel } from "./AcademicPanel";
import { Facts } from "./Facts";
import { MemberActions } from "./MemberActions";
import { MemberChats } from "./MemberChats";
import { MemberClubs } from "./MemberClubs";
import { MemberPush } from "./MemberPush";

function Panel({ title, children }: { title: string; children: ReactNode }) {
  return <Paper withBorder component="section" className={s.panel}><h2>{title}</h2>{children}</Paper>;
}
function Notices({ items, verb, empty }: { items: AdminMemberNotice[]; verb: string; empty: string }) {
  if (!items.length) return <p className={s.empty}>{empty}</p>;
  return (
    <ul className={s.list}>
      {items.map((n) => <li key={n.id}><a href={n.url} target="_blank" rel="noopener noreferrer">{n.title}</a><p className={s.meta}>{fullTime(n.at)}에 {verb}</p></li>)}
    </ul>
  );
}

export default function MemberPage() {
  const { id } = useParams<{ id: string }>(), { can } = useAdmin();
  const { data: m, error, reload } = useLoad(useCallback(() => getAdminMember(id), [id]));
  const loadQuestions = useCallback((page: number) => getAdminQuestions(page, id), [id]);
  if (error) return <div role="alert"><p>{error}</p><Button component={Link} href="/admin/members" variant="default">회원 목록으로</Button></div>;
  if (!m) return <p role="status">불러오고 있어요</p>;
  const { scores, total, fetchedAt } = m.competency?.result ?? {};

  return (
    <>
      <Link href="/admin/members" className={s.back}>회원 목록으로</Link>
      <div className={s.head}>
        {m.photoUrl ? <Avatar code="GATE" photo={adminPhotoUrl(m.photoUrl)} size={56} /> : null}<h1>{m.name}</h1><span>{m.studentId}</span>
        {m.suspensions.filter((x) => x.active).map((x) => <Badge key={x.id} color="crimson">{SCOPE[x.scope]} 정지</Badge>)}
        <MemberActions member={m} onChanged={() => void reload()} />
      </div>
      <Tabs defaultValue="info" keepMounted={false}>
        <Tabs.List>
          <Tabs.Tab value="info">기본 정보</Tabs.Tab>{can("MEMBER_ACTIVITY") ? <Tabs.Tab value="activity">활동</Tabs.Tab> : null}{can("CHAT_VIEW") ? <Tabs.Tab value="chats">채팅</Tabs.Tab> : null}
          {m.academic ? <Tabs.Tab value="academic">성적과 시간표</Tabs.Tab> : null}{can("QUESTION_VIEW") ? <Tabs.Tab value="questions">AI 질문</Tabs.Tab> : null}{can("CREDIT_VIEW") ? <Tabs.Tab value="credit">크레딧</Tabs.Tab> : null}
          <Tabs.Tab value="notices">공지</Tabs.Tab>{can("MEMBER_PUSH") ? <Tabs.Tab value="push">알림</Tabs.Tab> : null}<Tabs.Tab value="suspensions">제재</Tabs.Tab>
        </Tabs.List>
        <Tabs.Panel value="credit"><MemberCredit member={m} /></Tabs.Panel>
        <Tabs.Panel value="info">
          <Panel title="학교 정보">
            <Facts items={[["학번", m.studentId], ["이름", m.name], ["학과", m.major], ["학년", m.grade], ["학적", m.enrollmentStatus], ["가입", fullTime(m.joinedAt)]]} />
          </Panel>
          {can("CLUB_RUN") ? <Panel title="소속 동아리"><MemberClubs member={m} /></Panel> : null}
          <Panel title="학생이 적은 정보">
            <Facts items={[
              ["관심 분야", m.interests.join(", ")], ["하고 싶은 일", m.careerGoal],
              ...(m.academic ? [["평점", m.gpa], ["어학 점수", m.language && `${m.language.test} ${m.language.score}`]] satisfies [string, ReactNode][] : []),
              ["복수전공·부전공", m.secondMajor && `${m.secondMajor.kind === "DOUBLE" ? "복수전공" : "부전공"} ${m.secondMajor.department}`],
            ]} />
          </Panel>
          {m.competency ? <Panel title="역량 점수">
            {scores ? <><Facts items={[["총점", total], ...scores.map((x): [string, number] => [x.name, x.mine])]} /><p className={s.meta}>{fullTime(fetchedAt!)}에 받았어요</p></>
              : <p className={s.empty}>{m.competency.consented ? "동의했고 아직 점수를 받기 전이에요" : "학생이 동의하면 보여요"}</p>}
          </Panel> : null}
        </Tabs.Panel>
        {m.academic ? <Tabs.Panel value="academic"><AcademicPanel academic={m.academic} /></Tabs.Panel> : null}
        <Tabs.Panel value="questions" pt="md">
          <PagedList load={loadQuestions} unit="건" empty="학생이 AI에 질문하면 여기에 보여요">{(rows) => <QuestionList items={rows} />}</PagedList>
        </Tabs.Panel>
        <Tabs.Panel value="activity" pt="md"><ActivityList memberId={id} /></Tabs.Panel>
        <Tabs.Panel value="chats" pt="md"><MemberChats memberId={id} /></Tabs.Panel>
        <Tabs.Panel value="notices">
          <Panel title={`저장한 공지 ${m.saves.length}건`}><Notices items={m.saves} verb="저장했어요" empty="공지를 저장하면 여기에 보여요" /></Panel>
          <Panel title={`열어 본 공지 ${m.views.length}건`}><Notices items={m.views} verb="열어 봤어요" empty="공지를 열어 보면 여기에 보여요" /></Panel>
        </Tabs.Panel>
        <Tabs.Panel value="push"><MemberPush memberId={id} /></Tabs.Panel>
        <Tabs.Panel value="suspensions" pt="md">
          {m.suspensions.length ? <SuspensionList items={m.suspensions} onLifted={() => void reload()} /> : <p className={s.empty}>정지한 적이 없어요</p>}
        </Tabs.Panel>
      </Tabs>
    </>
  );
}
