import { Badge, Button, Table } from "@mantine/core";
import { useState } from "react";
import { adminClubApi, putClubPostHidden, type ClubPost, type ClubPostType } from "@/lib/api";
import { postAbout, seoulToday } from "@/lib/club";
import s from "../../members/members.module.css";
import { useAct } from "../useAct";
import type { TabProps } from "./parts";
import { PostForm } from "./PostForm";

/** 모집 글이나 소식. onApplications를 주면 세종캠퍼스로 받는 글의 지원서를 연다 */
export function PostTable({ club: { club: { id, posts } }, reload, type, empty, onApplications }: Pick<TabProps, "club" | "reload"> & { type: ClubPostType; empty: string; onApplications?: (postId: string) => void }) {
  const { busy, act, ask, dialog } = useAct(), [today] = useState(seoulToday), [editing, setEditing] = useState<{ old?: ClubPost } | null>(null), rows = posts.filter((it) => it.type === type);
  const change = (action: () => Promise<unknown>, done: string) => act(async () => { await action(); await reload(); }, done);
  const drop = (post: ClubPost) => ask({ title: "이 글을 지울까요?", desc: "되돌릴 수 없어요. 운영진이 쓴 글은 지운 글에 남고, 관리자가 쓴 글은 바로 사라져요.", label: "지우기", run: () => change(() => adminClubApi.deletePost(id, post.id), "글을 지웠어요") });
  if (editing) return <PostForm clubId={id} type={type} old={editing.old} onClose={() => setEditing(null)} onDone={() => { setEditing(null); void reload(); }} />;
  return (
    <>
      <div className={s.buttons} style={{ marginBottom: 16 }}><Button onClick={() => setEditing({})}>{type === "RECRUIT" ? "모집 글 쓰기" : "소식 쓰기"}</Button></div>
      {rows.length ? (
        <div className={s.scroll}>
          <Table className={s.table} verticalSpacing="sm" horizontalSpacing="lg" withTableBorder>
            <Table.Thead><Table.Tr><Table.Th>글</Table.Th><Table.Th>{type === "RECRUIT" ? "모집" : "올린 날"}</Table.Th><Table.Th>처리</Table.Th></Table.Tr></Table.Thead>
            <Table.Tbody>
              {rows.map((it) => (
                <Table.Tr key={it.id}>
                  <Table.Td className={s.text}><strong>{it.title}</strong>{it.hidden ? <> <Badge color="gray" size="md">숨겼어요</Badge></> : null}<br /><span className={s.answer}>{it.content}</span></Table.Td>
                  <Table.Td>{postAbout(it, today)}</Table.Td>
                  <Table.Td>
                    {onApplications && it.applyType === "IN_APP" ? <Button size="compact-md" mr={8} onClick={() => onApplications(it.id)}>지원서 보기</Button> : null}
                    <Button size="compact-md" variant="default" mr={8} onClick={() => setEditing({ old: it })}>고치기</Button>
                    <Button size="compact-md" variant="default" mr={8} disabled={busy} onClick={() => void change(() => putClubPostHidden(it.id, !it.hidden), it.hidden ? "글을 다시 보여요" : "글을 숨겼어요")}>{it.hidden ? "다시 보이기" : "숨기기"}</Button>
                    <Button size="compact-md" variant="default" disabled={busy} onClick={() => drop(it)}>지우기</Button>
                  </Table.Td>
                </Table.Tr>
              ))}
            </Table.Tbody>
          </Table>
        </div>
      ) : <p className={s.empty}>{empty}</p>}
      {dialog}
    </>
  );
}
