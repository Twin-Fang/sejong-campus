"use client";

import { Button, Table, Tabs } from "@mantine/core";
import { getAdminActivity, getAdminQuestions } from "@/lib/api";
import { useAdmin } from "../adminMe";
import { ActivityList } from "../members/ActivityList";
import { fullTime } from "../members/format";
import s from "../members/members.module.css";
import { PagedList } from "../members/PagedList";
import { QuestionList } from "../members/QuestionList";
import { useLoad } from "../useLoad";

const nothing = async () => null;

export default function ActivityPage() {
  const { can } = useAdmin(), all = can("MEMBER_ACTIVITY"), questions = can("QUESTION_VIEW");
  const { data, error, reload } = useLoad(all ? getAdminActivity : nothing);
  const waiting = error ? <div role="alert"><p>{error}</p><Button variant="default" onClick={() => void reload()}>다시 시도하기</Button></div> : <p role="status">불러오고 있어요</p>;
  return (
    <Tabs defaultValue={all ? "all" : "questions"} keepMounted={false}>
      <Tabs.List>{all ? <Tabs.Tab value="all">학생 활동</Tabs.Tab> : null}{questions ? <Tabs.Tab value="questions">AI 질문</Tabs.Tab> : null}{all ? <><Tabs.Tab value="logins">오늘 로그인 실패</Tabs.Tab><Tabs.Tab value="crawls">공지 수집</Tabs.Tab></> : null}</Tabs.List>
      <Tabs.Panel value="all" pt="md"><p className={s.meta}>최근 30일 동안의 활동이에요. 더 오래된 활동은 회원 화면에서 볼 수 있어요.</p><ActivityList /></Tabs.Panel>
      <Tabs.Panel value="questions" pt="md">
        <PagedList load={getAdminQuestions} unit="건" empty="학생이 AI에 질문하면 여기에 보여요">{(rows) => <QuestionList items={rows} showMember />}</PagedList>
      </Tabs.Panel>
      <Tabs.Panel value="logins" pt="md">
        {!data ? waiting : !data.loginFailures.length ? <p className={s.empty}>오늘은 로그인에 실패한 학번이 없어요</p> : (
          <div className={s.scroll}>
            <Table className={s.table} withTableBorder>
              <Table.Thead><Table.Tr><Table.Th>학번</Table.Th><Table.Th>주소</Table.Th><Table.Th>실패</Table.Th></Table.Tr></Table.Thead>
              <Table.Tbody>{data.loginFailures.map((x) => <Table.Tr key={`${x.studentId} ${x.address}`}><Table.Td>{x.studentId}</Table.Td><Table.Td>{x.address}</Table.Td><Table.Td>{x.failureCount}번</Table.Td></Table.Tr>)}</Table.Tbody>
            </Table>
          </div>
        )}
      </Tabs.Panel>
      <Tabs.Panel value="crawls" pt="md">
        {!data ? waiting : !data.crawlFinishedAt.length ? <p className={s.empty}>수집을 마치면 여기에 보여요</p>
          : <ul className={s.list}>{data.crawlFinishedAt.map((x) => <li key={x}>{fullTime(x)}에 수집을 마쳤어요</li>)}</ul>}
      </Tabs.Panel>
    </Tabs>
  );
}
