"use client";

import { Table } from "@mantine/core";
import { getAdminActions, type AdminAction } from "@/lib/api";
import { fullTime } from "../members/format";
import s from "../members/members.module.css";
import { PagedList } from "../members/PagedList";

const TYPE: Record<AdminAction["type"], string> = { VIEW: "회원 정보를 봤어요", SUSPEND: "정지했어요", LIFT: "정지를 풀었어요", WITHDRAW: "탈퇴시켰어요", RESET_QUESTIONS: "질문 횟수를 초기화했어요", LOGIN_UNLOCK: "로그인 제한을 풀었어요", EXAM_REMOVE: "족보를 삭제했어요",
  CHAT_VIEW: "채팅 대화를 봤어요", CHAT_HIDE: "채팅 메시지를 숨겼어요", CHAT_RESTORE: "채팅 메시지를 다시 보이게 했어요", CHAT_DISMISS: "채팅 신고를 문제없음으로 뒀어요",
  POST_HIDE: "커뮤니티 글을 숨겼어요", POST_RESTORE: "커뮤니티 글을 다시 보이게 했어요", POST_DISMISS: "커뮤니티 글 신고를 문제없음으로 뒀어요",
  COMMENT_HIDE: "댓글을 숨겼어요", COMMENT_RESTORE: "댓글을 다시 보이게 했어요", COMMENT_DISMISS: "댓글 신고를 문제없음으로 뒀어요",
  MARKET_HIDE: "장터 글을 숨겼어요", MARKET_RESTORE: "장터 글을 다시 보이게 했어요", MARKET_DISMISS: "장터 글 신고를 문제없음으로 뒀어요",
  CLUB_MEMBER_ADD: "동아리 부원으로 넣었어요", CLUB_MEMBER_REMOVE: "동아리 부원에서 뺐어요" };

export default function ActionsPage() {
  return (
    <PagedList load={getAdminActions} unit="건" empty="회원을 보거나 처리하면 여기에 남아요">
      {(rows) => (
        <div className={s.scroll}>
          <Table className={s.table} verticalSpacing="sm" horizontalSpacing="lg" withTableBorder>
            <Table.Thead><Table.Tr><Table.Th>시각</Table.Th><Table.Th>관리자</Table.Th><Table.Th>한 일</Table.Th><Table.Th>학번</Table.Th><Table.Th>내용</Table.Th></Table.Tr></Table.Thead>
            <Table.Tbody>
              {rows.map((x) => <Table.Tr key={x.id}><Table.Td>{fullTime(x.createdAt)}</Table.Td><Table.Td>{x.adminName}</Table.Td><Table.Td>{/* 다른 버전의 서버가 남긴 모르는 종류도 올 수 있다 */ TYPE[x.type] ?? "다른 일을 했어요"}</Table.Td><Table.Td>{x.studentId || "탈퇴한 학생"}</Table.Td><Table.Td className={s.text}>{x.detail || "–"}</Table.Td></Table.Tr>)}
            </Table.Tbody>
          </Table>
        </div>
      )}
    </PagedList>
  );
}
