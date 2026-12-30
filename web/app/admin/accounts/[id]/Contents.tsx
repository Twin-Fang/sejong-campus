import { Badge, Button, SegmentedControl, Table } from "@mantine/core";
import { useCallback, useState } from "react";
import { adminOfficialApi, type FeedTarget, type OfficialContent } from "@/lib/api";
import { AdminLink as Link } from "../../AdminLink";
import { Deleted } from "../../members/Deleted";
import { fullTime } from "../../members/format";
import s from "../../members/members.module.css";
import { PagedList } from "../../members/PagedList";
import type { Asked } from "./InputModal";

const TARGETS: { value: FeedTarget; label: string }[] = [{ value: "FEED_POST", label: "글" }, { value: "STORY", label: "스토리" }, { value: "FEED_COMMENT", label: "댓글" }];
type Props = { id: string; busy: boolean; change: (action: () => Promise<unknown>, done: string) => Promise<boolean>; ask: (asked: Asked) => void };

/** 단체의 이름으로 올린 것. 숨겼거나 운영자가 지운 것도 보인다 */
export function Contents({ id, busy, change, ask }: Props) {
  const [target, setTarget] = useState<FeedTarget>("FEED_POST"), load = useCallback((page: number) => adminOfficialApi.getContents(id, target, page), [id, target]);
  const hide = (it: OfficialContent, reload: () => void) => ask({ title: "숨길까요?", desc: "학생에게 보이지 않아요. 맡은 학생에게 까닭을 알리고, 언제든 되돌릴 수 있어요.", label: "까닭", placeholder: "예: 다른 학생의 얼굴이 허락 없이 나왔어요", action: "숨기기", run: async (reason) => { const ok = await change(() => adminOfficialApi.hide(target, it.id, reason), "숨겼어요"); if (ok) reload(); return ok; } });
  return (
    <>
      <SegmentedControl aria-label="올린 것의 종류" mb="md" value={target} onChange={(next) => setTarget(next as FeedTarget)} data={TARGETS} />
      <PagedList key={target} load={load} unit="개" empty="단체 이름으로 올리면 여기에 보여요">
        {(rows, reload) => (
          <div className={s.scroll}>
            <Table className={s.table} verticalSpacing="sm" horizontalSpacing="lg" withTableBorder>
              <Table.Thead><Table.Tr>{["내용", "실제로 올린 학생", "올린 때", "신고", "상태", "처리"].map((it) => <Table.Th key={it}>{it}</Table.Th>)}</Table.Tr></Table.Thead>
              <Table.Tbody>
                {rows.map((it) => (
                  <Table.Tr key={it.id}>
                    <Table.Td className={s.text}>
                      {it.files.length ? <div style={{ display: "flex", flexWrap: "wrap", gap: 6, marginBottom: 6 }}>{it.files.map((file, i) => {
                        const url = adminOfficialApi.fileUrl(target, it.id, file);
                        // eslint-disable-next-line @next/next/no-img-element -- 관리자 쿠키로 받는 사진이라 next/image를 쓸 수 없다
                        return <a key={file.id} href={url} target="_blank" rel="noreferrer"><img src={url} alt={`사진 ${i + 1}`} width={48} height={48} loading="lazy" style={{ display: "block", borderRadius: 8, objectFit: "cover" }} /></a>;
                      })}</div> : null}
                      {it.content || "글 없이 올렸어요"}
                    </Table.Td>
                    <Table.Td>{it.uploader ? <><Link href={`/admin/members/${it.uploader.memberId}`}>{it.uploader.name}</Link><br /><small>{it.uploader.studentId}</small></> : "탈퇴한 학생"}</Table.Td>
                    <Table.Td>{fullTime(it.createdAt)}</Table.Td>
                    <Table.Td>{it.reportCount ? <Link href="/admin/reports?kind=FEED">{it.reportCount}건</Link> : "없어요"}</Table.Td>
                    <Table.Td className={s.text}>{it.deletedAt ? <><Deleted at={it.deletedAt} />{it.deletedBy ? <><br /><small>{it.deletedBy} 님이 지웠어요</small></> : null}</> : it.hidden ? <><Badge color="orange" variant="light">숨겼어요</Badge>{it.hiddenReason ? <><br /><small>{it.hiddenReason}</small></> : null}</> : <Badge color="teal" variant="light">보여요</Badge>}</Table.Td>
                    <Table.Td>{it.deletedAt ? "–" : it.hidden ? <Button size="compact-md" variant="default" disabled={busy} onClick={() => void change(() => adminOfficialApi.show(target, it.id), "다시 보이게 했어요").then((ok) => { if (ok) reload(); })}>되돌리기</Button> : <Button size="compact-md" variant="default" disabled={busy} onClick={() => hide(it, reload)}>숨기기</Button>}</Table.Td>
                  </Table.Tr>
                ))}
              </Table.Tbody>
            </Table>
          </div>
        )}
      </PagedList>
      <p className={s.meta}>실제로 올린 학생은 관리자와 같은 단체를 맡은 학생에게만 보여요.</p>
    </>
  );
}
