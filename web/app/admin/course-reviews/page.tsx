"use client";

import { Button, SegmentedControl, Table } from "@mantine/core";
import { useCallback, useState } from "react";
import { getReportedReviews, moderateReview } from "@/lib/api";
import { detailLabels } from "@/lib/courseReview";
import { toast, toastError } from "@/lib/toast";
import { AdminLink as Link } from "../AdminLink";
import { Deleted } from "../members/Deleted";
import { fullTime } from "../members/format";
import s from "../members/members.module.css";
import { PagedList } from "../members/PagedList";
import { refreshPending } from "../AdminNav";
import { ReporterLink } from "../reports/ReporterLink";
import { useFail } from "../useLoad";

const ACTIONS = { HIDE: ["숨기기", "강의평을 숨겼어요"], DISMISS: ["문제없음", "문제없음으로 처리했어요"], RESTORE: ["다시 보이기", "강의평을 다시 보이게 했어요"] } as const;

/** 신고된 강의평. 쓴 학생은 관리자에게만 보인다. */
export default function CourseReviewReportsPage() {
  const fail = useFail();
  const [hidden, setHidden] = useState(false);
  const [busy, setBusy] = useState(false);
  const load = useCallback((page: number) => getReportedReviews(hidden, page), [hidden]);

  async function act(id: string, action: keyof typeof ACTIONS, deleted: boolean, reload: () => void) {
    setBusy(true);
    try {
      await moderateReview(id, action);
      toast(deleted ? "신고를 확인했어요" : ACTIONS[action][1]);
      reload();
      refreshPending();
    } catch (err) {
      const message = fail(err, "지금은 처리하지 못했어요. 잠시 뒤 다시 시도해 주세요.");
      if (message) toastError(message);
    } finally {
      setBusy(false);
    }
  }
  return (
    <>
      <SegmentedControl aria-label="처리 상태" value={hidden ? "hidden" : "open"} onChange={(next) => setHidden(next === "hidden")} data={[{ value: "open", label: "확인할 신고" }, { value: "hidden", label: "숨긴 강의평" }]} />
      <PagedList key={String(hidden)} load={load} unit="건" empty={hidden ? "숨긴 강의평이 여기에 모여요" : "확인할 신고를 모두 봤어요"}>
        {(rows, reload) => (
          <div className={s.scroll}>
            <Table className={s.table} verticalSpacing="sm" horizontalSpacing="lg" withTableBorder>
              <Table.Thead><Table.Tr><Table.Th>강의</Table.Th><Table.Th>내용</Table.Th><Table.Th>글쓴이</Table.Th><Table.Th>신고</Table.Th><Table.Th>처리</Table.Th></Table.Tr></Table.Thead>
              <Table.Tbody>
                {rows.map((x) => (
                  <Table.Tr key={x.id}>
                    <Table.Td>{x.courseName}<br />{x.instructor} · {x.rating}점</Table.Td>
                    <Table.Td className={s.text}>{x.content}{detailLabels(x).map(([name, label]) => <div key={name}>{name}: {label}</div>)}{x.deletedAt ? <div><Deleted at={x.deletedAt} /></div> : null}</Table.Td>
                    <Table.Td><Link href={`/admin/members/${x.memberId}`}>{x.studentId} {x.name}</Link></Table.Td>
                    <Table.Td>{x.reports.map((r, i) => <div key={i}>{r.reason} · <ReporterLink reporter={r.reporter} /></div>)}</Table.Td>
                    <Table.Td>
                      {(x.deletedAt ? hidden ? [] : ["DISMISS"] as const : hidden ? ["RESTORE"] as const : ["HIDE", "DISMISS"] as const).map((action) => <Button key={action} size="compact-md" mr={8} variant={action === "HIDE" ? "filled" : "default"} disabled={busy} onClick={() => void act(x.id, action, !!x.deletedAt, reload)}>{x.deletedAt ? "신고 확인하기" : ACTIONS[action][0]}</Button>)}
                      {x.hiddenAt ? <div>{fullTime(x.hiddenAt)} · {x.hiddenBy}</div> : null}
                    </Table.Td>
                  </Table.Tr>
                ))}
              </Table.Tbody>
            </Table>
          </div>
        )}
      </PagedList>
    </>
  );
}
