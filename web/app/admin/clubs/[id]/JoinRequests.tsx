import { Button, Checkbox, Modal, Table, Textarea } from "@mantine/core";
import { useCallback, useState } from "react";
import { adminClubApi, type ClubJoinRequests } from "@/lib/api";
import { approveAllAsk, joinDone, joinNames, REJECT_ABOUT } from "@/lib/club";
import { toast } from "@/lib/toast";
import { whenLabel } from "@/lib/when";
import s from "../../members/members.module.css";
import { useLoad } from "../../useLoad";
import { useAct } from "../useAct";
import { Panel, Waiting } from "./parts";

type Request = ClubJoinRequests["requests"][number];

/** 초대 링크로 온 가입 신청. 승인하면 onApproved로 명부를 다시 읽는다 */
export function JoinRequests({ clubId, onApproved }: { clubId: string; onApproved: () => Promise<unknown> }) {
  const { data, error, reload } = useLoad(useCallback(() => adminClubApi.getJoinRequests(clubId), [clubId])), { busy, act, ask, dialog } = useAct();
  const [picked, setPicked] = useState<string[]>([]), [rejecting, setRejecting] = useState<{ requests: Request[]; reason: string } | null>(null);
  if (!data) return <Panel title="가입 신청"><Waiting error={error} /></Panel>;
  const { requests, rejectReason } = data, chosen = requests.filter((it) => picked.includes(it.id)), all = !!requests.length && chosen.length === requests.length;
  // 이미 처리한 신청이면 실패해도 목록을 다시 읽는다
  const handle = (targets: Request[], did: string, action: (ids: string[]) => Promise<{ handled: number }>) => act(async () => {
    try { toast(joinDone(targets, (await action(targets.map((it) => it.id))).handled, did)); } finally { setPicked([]); await reload(); }
  });
  const approve = (targets: Request[]) => handle(targets, "승인", (ids) => adminClubApi.approveJoin(clubId, ids)).then((ok) => { if (ok) void onApproved(); });
  const reject = async (targets: Request[], reason: string) => { await handle(targets, "거절", (ids) => adminClubApi.rejectJoin(clubId, ids, reason)); setRejecting(null); };
  const count = chosen.length ? `${chosen.length}명 ` : "";
  return (
    <Panel title={requests.length ? `가입 신청 ${requests.length}명` : "가입 신청"}>
      {requests.length ? (
        <>
          <div className={s.buttons} style={{ marginBottom: 16 }}>
            <Button disabled={busy} onClick={() => ask({ ...approveAllAsk(requests.length), run: () => approve(requests) })}>모두 승인하기</Button>
            <Button variant="default" disabled={busy || !chosen.length} onClick={() => void approve(chosen)}>{count}승인하기</Button>
            <Button variant="default" disabled={busy || !chosen.length} onClick={() => setRejecting({ requests: chosen, reason: rejectReason })}>{count}거절하기</Button>
          </div>
          <div className={s.scroll}>
            <Table className={s.table} verticalSpacing="sm" horizontalSpacing="lg" withTableBorder>
              <Table.Thead><Table.Tr><Table.Th><Checkbox aria-label="모두 고르기" checked={all} indeterminate={!all && !!chosen.length} onChange={() => setPicked(all ? [] : requests.map((it) => it.id))} /></Table.Th><Table.Th>이름</Table.Th><Table.Th>학번</Table.Th><Table.Th>학과</Table.Th><Table.Th>신청한 때</Table.Th><Table.Th>처리</Table.Th></Table.Tr></Table.Thead>
              <Table.Tbody>
                {requests.map((it) => (
                  <Table.Tr key={it.id}>
                    <Table.Td><Checkbox aria-label={`${it.name} 고르기`} checked={picked.includes(it.id)} onChange={(e) => setPicked(e.target.checked ? [...picked, it.id] : picked.filter((id) => id !== it.id))} /></Table.Td>
                    <Table.Td>{it.name}</Table.Td><Table.Td>{it.studentId}</Table.Td><Table.Td>{it.major ?? "-"}</Table.Td><Table.Td>{whenLabel(it.requestedAt)}</Table.Td>
                    <Table.Td><Button size="compact-md" mr={8} disabled={busy} onClick={() => void approve([it])}>승인하기</Button><Button size="compact-md" variant="default" disabled={busy} onClick={() => setRejecting({ requests: [it], reason: rejectReason })}>거절하기</Button></Table.Td>
                  </Table.Tr>
                ))}
              </Table.Tbody>
            </Table>
          </div>
        </>
      ) : <p>새 신청이 오면 여기에 보여요.</p>}
      <Modal opened={!!rejecting} onClose={() => setRejecting(null)} title={rejecting ? `${joinNames(rejecting.requests)}의 신청을 거절할까요?` : ""} centered closeButtonProps={{ "aria-label": "닫기" }}>
        {rejecting ? (
          <form className={s.form} onSubmit={(e) => { e.preventDefault(); void reject(rejecting.requests, rejecting.reason); }}>
            <Textarea label="학생에게 보낼 글" description={REJECT_ABOUT} maxLength={200} autosize minRows={3} value={rejecting.reason} onChange={(e) => setRejecting({ ...rejecting, reason: e.target.value })} />
            <div className={s.confirm}><Button variant="default" onClick={() => setRejecting(null)}>닫기</Button><Button type="submit" loading={busy}>거절하기</Button></div>
          </form>
        ) : null}
      </Modal>
      {dialog}
    </Panel>
  );
}
