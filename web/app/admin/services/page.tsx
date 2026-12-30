"use client";

import { Button, Modal, SegmentedControl, Table, Textarea, TextInput } from "@mantine/core";
import { useCallback, useState, type FormEvent } from "react";
import { adminFileUrl, createShowcaseAd, deleteShowcaseAd, getAdminShowcases, putShowcaseAd, putShowcaseStatus, type AdminShowcase, type ShowcaseAd, type ShowcaseStatus } from "@/lib/api";
import { categoryLabel, STATUS_LABELS } from "@/lib/showcase";
import { toast, toastError } from "@/lib/toast";
import { AdminLink as Link } from "../AdminLink";
import { Deleted } from "../members/Deleted";
import { fullTime } from "../members/format";
import s from "../members/members.module.css";
import { PagedList } from "../members/PagedList";
import { refreshPending } from "../AdminNav";
import { useFail } from "../useLoad";

type Tab = ShowcaseStatus | "DELETED";
const TABS: { value: Tab; label: string }[] = [
  { value: "PENDING", label: "확인할 신청" }, { value: "APPROVED", label: "공개 중" }, { value: "REJECTED", label: "돌려보낸 신청" }, { value: "HIDDEN", label: "숨긴 서비스" }, { value: "DELETED", label: "지운 서비스" },
];
type Rejecting = { row: AdminShowcase; reload: () => void };
/** ad가 있으면 기간을 바꾸고, 없으면 새 광고를 넣는다 */
type Advertising = { row: AdminShowcase; ad?: ShowcaseAd; reload: () => void };

/** 세종 앱 모음의 승인, 반려, 숨기기와 광고 기간 */
export default function ServicesAdminPage() {
  const fail = useFail();
  const [status, setStatus] = useState<Tab>("PENDING");
  const [busy, setBusy] = useState(false);
  const [rejecting, setRejecting] = useState<Rejecting | null>(null), [reason, setReason] = useState("");
  const [advertising, setAdvertising] = useState<Advertising | null>(null), [startsOn, setStartsOn] = useState(""), [endsOn, setEndsOn] = useState("");
  const [dropping, setDropping] = useState<{ ad: ShowcaseAd; reload: () => void } | null>(null);
  const load = useCallback((page: number) => getAdminShowcases(status, page), [status]);

  async function act(action: () => Promise<unknown>, done: string, reload: () => void) {
    setBusy(true);
    try {
      await action();
      toast(done);
      setRejecting(null);
      setAdvertising(null);
      setDropping(null);
    } catch (err) {
      const message = fail(err, "지금은 처리하지 못했어요. 잠시 뒤 다시 시도해 주세요.");
      if (message) toastError(message);
    } finally {
      // 409처럼 실패해도 바뀐 내용을 다시 읽어 보여 준다
      reload();
      refreshPending();
      setBusy(false);
    }
  }
  const change = (row: AdminShowcase, next: ShowcaseStatus, rejectReason: string | null, done: string, reload: () => void) =>
    act(() => putShowcaseStatus(row.showcase.id, { status: next, rejectReason, version: row.version }), done, reload);
  function openAd(next: Advertising) {
    setStartsOn(next.ad?.startsOn ?? "");
    setEndsOn(next.ad?.endsOn ?? "");
    setAdvertising(next);
  }
  function saveAd(e: FormEvent) {
    e.preventDefault();
    if (!advertising) return;
    const { row, ad, reload } = advertising, period = { startsOn, endsOn };
    void act(() => (ad ? putShowcaseAd(ad.id, period) : createShowcaseAd(row.showcase.id, period)), ad ? "광고 기간을 바꿨어요" : "광고를 넣었어요", reload);
  }
  return (
    <>
      <SegmentedControl aria-label="처리 상태" value={status} onChange={(next) => setStatus(next as Tab)} data={TABS} />
      <PagedList key={status} load={load} unit="개" empty={status === "PENDING" ? "확인할 신청을 모두 봤어요" : `${status === "DELETED" ? "학생이 지운" : STATUS_LABELS[status]} 서비스가 여기에 모여요`}>
        {(rows, reload) => (
          <div className={s.scroll}>
            <Table className={s.table} verticalSpacing="sm" horizontalSpacing="lg" withTableBorder>
              <Table.Thead><Table.Tr><Table.Th>서비스</Table.Th><Table.Th>신청과 처리</Table.Th><Table.Th>광고</Table.Th><Table.Th>처리</Table.Th></Table.Tr></Table.Thead>
              <Table.Tbody>
                {rows.map((row) => {
                  const x = row.showcase;
                  return (
                    <Table.Tr key={x.id}>
                      <Table.Td className={s.text}>
                        <strong>{x.name}</strong> · {categoryLabel(x.category)} · {x.maker}<br />{x.summary}
                        <details><summary>자세한 소개</summary><p style={{ whiteSpace: "pre-wrap" }}>{x.description}</p></details>
                        {x.webUrl ? <div><a href={x.webUrl} target="_blank" rel="noopener noreferrer">{x.webUrl}</a></div> : null}
                        {x.appUrl ? <div><a href={x.appUrl} target="_blank" rel="noopener noreferrer">{x.appUrl}</a></div> : null}
                        {x.image ? <div><a href={adminFileUrl(x.image.url)} target="_blank" rel="noopener noreferrer">이미지 보기</a></div> : null}
                        {row.status === "APPROVED" && !row.deletedAt ? <div><Link href={`/services/${x.id}`}>소개 화면 보기</Link></div> : null}
                      </Table.Td>
                      <Table.Td>
                        {fullTime(row.createdAt)} 신청
                        {row.handledAt ? <><br />{fullTime(row.handledAt)} {row.handledBy} 님이 처리</> : null}
                        {row.deletedAt ? <><br /><Deleted at={row.deletedAt} /></> : null}
                        {row.rejectReason ? <><br />이유: {row.rejectReason}</> : null}
                      </Table.Td>
                      <Table.Td>
                        {row.ads.map((ad) => (
                          <div key={ad.id}>
                            {ad.startsOn} ~ {ad.endsOn}<br />노출 {ad.impressionCount.toLocaleString("ko-KR")} · 클릭 {ad.clickCount.toLocaleString("ko-KR")} · {ad.createdBy}<br />
                            {row.deletedAt ? null : <>
                              <Button size="compact-sm" variant="default" mr={8} mb={8} disabled={busy} onClick={() => openAd({ row, ad, reload })}>기간 바꾸기</Button>
                              <Button size="compact-sm" variant="default" mb={8} disabled={busy} onClick={() => setDropping({ ad, reload })}>광고 지우기</Button>
                            </>}
                          </div>
                        ))}
                        {row.status === "APPROVED" && !row.deletedAt ? <Button size="compact-md" variant="default" disabled={busy} onClick={() => openAd({ row, reload })}>광고 넣기</Button> : row.ads.length ? null : "-"}
                      </Table.Td>
                      <Table.Td>
                        {row.deletedAt ? "-" : row.status === "APPROVED" ? (
                          <Button size="compact-md" variant="default" disabled={busy} onClick={() => void change(row, "HIDDEN", null, "서비스를 숨겼어요", reload)}>숨기기</Button>
                        ) : (
                          <Button size="compact-md" mr={8} disabled={busy} onClick={() => void change(row, "APPROVED", null, "서비스를 공개했어요", reload)}>승인하기</Button>
                        )}
                        {row.status === "PENDING" && !row.deletedAt ? <Button size="compact-md" variant="default" disabled={busy} onClick={() => { setReason(""); setRejecting({ row, reload }); }}>돌려보내기</Button> : null}
                      </Table.Td>
                    </Table.Tr>
                  );
                })}
              </Table.Tbody>
            </Table>
          </div>
        )}
      </PagedList>
      <Modal opened={!!rejecting} onClose={() => setRejecting(null)} title={`${rejecting?.row.showcase.name ?? ""} 신청을 돌려보낼까요?`} centered closeButtonProps={{ "aria-label": "닫기" }}>
        <Textarea label="돌려보내는 이유" description="신청한 학생에게 그대로 보여요" maxLength={200} autosize minRows={3} value={reason} onChange={(e) => setReason(e.currentTarget.value)} />
        <div className={s.confirm} style={{ marginTop: 16 }}>
          <Button variant="default" onClick={() => setRejecting(null)}>닫기</Button>
          <Button loading={busy} disabled={!reason.trim()} onClick={() => { if (rejecting) void change(rejecting.row, "REJECTED", reason.trim(), "신청을 돌려보냈어요", rejecting.reload); }}>돌려보내기</Button>
        </div>
      </Modal>
      <Modal opened={!!advertising} onClose={() => setAdvertising(null)} title={`${advertising?.row.showcase.name ?? ""} 광고 기간`} centered closeButtonProps={{ "aria-label": "닫기" }}>
        <form onSubmit={saveAd}>
          <TextInput type="date" label="시작하는 날" required value={startsOn} onChange={(e) => setStartsOn(e.currentTarget.value)} />
          <TextInput type="date" label="끝나는 날" description="끝나는 날까지 보여요" required mt="sm" min={startsOn} value={endsOn} onChange={(e) => setEndsOn(e.currentTarget.value)} />
          <div className={s.confirm} style={{ marginTop: 16 }}>
            <Button variant="default" onClick={() => setAdvertising(null)}>닫기</Button>
            <Button type="submit" loading={busy}>저장하기</Button>
          </div>
        </form>
      </Modal>
      <Modal opened={!!dropping} onClose={() => setDropping(null)} title="광고를 지울까요?" centered closeButtonProps={{ "aria-label": "닫기" }}>
        <p>노출과 클릭 수도 함께 지워요. 되돌릴 수 없어요.</p>
        <div className={s.confirm}>
          <Button variant="default" onClick={() => setDropping(null)}>닫기</Button>
          <Button loading={busy} onClick={() => { if (dropping) void act(() => deleteShowcaseAd(dropping.ad.id), "광고를 지웠어요", dropping.reload); }}>광고 지우기</Button>
        </div>
      </Modal>
    </>
  );
}
