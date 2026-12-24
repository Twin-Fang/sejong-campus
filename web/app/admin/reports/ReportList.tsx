"use client";

import { useCallback, useLayoutEffect, useRef, useState } from "react";
import { Button } from "@/components/Button";
import { getChatReports, getCommunityReports, type Paged, type ReportedContent, type ReportedMessage } from "@/lib/api";
import { toast, toastError } from "@/lib/toast";
import a from "../admin.module.css";
import { CHAT_REPORTS, REPORTS, setOpenCount } from "../AdminNav";
import s from "../notices/review.module.css";
import { useFail, useLoad } from "../useLoad";
import { ReportDetail, TargetLine } from "./ReportDetail";

const PAGE = 20;

export function ReportList({ kind, open }: { kind: "COMMUNITY" | "CHAT"; open: boolean }) {
  const [size, setSize] = useState(PAGE);
  const load = useCallback(async () => {
    const next: Paged<ReportedContent | ReportedMessage> = await (kind === "CHAT" ? getChatReports : getCommunityReports)(open, size);
    if (open) setOpenCount(next.page.totalElements, kind === "CHAT" ? CHAT_REPORTS : REPORTS);
    return next;
  }, [kind, open, size]);
  const { data, error, reload } = useLoad(load);
  const fail = useFail();
  const [selected, setSelected] = useState<string | null>(null);
  const [busy, setBusy] = useState(false);
  const items = data?.content;
  const picked = items?.find((r) => r.id === selected);
  const shown = picked ?? items?.[0]; // 넓은 화면은 고르기 전에도 첫 건을 보인다. 휴대폰은 CSS로 목록만 보인다

  // 좁은 화면은 상세를 여는 동안 목록을 숨겨 스크롤을 잃는다. 열면 맨 위, 닫히면 보던 자리로 돌린다
  const listTop = useRef(0), opened = !!picked;
  useLayoutEffect(() => { if (matchMedia("(max-width: 960px)").matches) window.scrollTo(0, opened ? 0 : listTop.current); }, [opened]);

  async function run(work: () => Promise<unknown>, done: string) {
    setBusy(true);
    try {
      await work();
      toast(done);
    } catch (err) {
      const message = fail(err, "지금은 처리하지 못했어요. 잠시 뒤 다시 시도해 주세요.");
      if (message) toastError(message);
    }
    await reload();
    setBusy(false);
  }

  if (error) return <div className={s.empty} role="alert"><p>{error}</p><Button onClick={() => void reload()}>다시 시도하기</Button></div>;
  if (!items) return <p role="status">불러오고 있어요</p>;
  if (!shown) return <p className={s.empty}>{open ? "확인할 신고를 모두 봤어요" : "처리한 신고가 여기에 모여요"}</p>;
  return (
    <div className={picked ? `${s.split} ${s.picked}` : s.split}>
      <div className={s.side}>
        <ul className={s.list}>
          {items.map((r) => (
            <li key={r.id}>
              <button type="button" className={s.row} aria-current={r.id === shown.id ? "true" : undefined} onClick={() => { listTop.current = window.scrollY; setSelected(r.id); }}>
                <TargetLine report={r} />
                <strong>{r.target === "POST" ? r.title : r.content || `사진 ${r.files.length}장`}</strong>
                <span className={s.summary}>신고 {r.reports.length}건{r.hidden ? " · 숨겼어요" : ""}</span>
              </button>
            </li>
          ))}
        </ul>
        {items.length < data.page.totalElements ? <Button onClick={() => setSize(size + PAGE)}>더 보기</Button> : null}
      </div>
      <div className={s.detail}>
        <button type="button" className={`${a.textButton} ${s.back}`} onClick={() => setSelected(null)}>목록으로</button>
        <ReportDetail key={shown.id} report={shown} open={open} busy={busy} run={run} />
      </div>
    </div>
  );
}
