"use client";

import { useCallback, useLayoutEffect, useRef, useState } from "react";
import { Button } from "@/components/Button";
import { Icon } from "@/components/Icon";
import { getAdminInquiries, type InquiryStatus, type InquiryType } from "@/lib/api";
import { typeLabel } from "@/lib/inquiry";
import { toast, toastError } from "@/lib/toast";
import a from "../admin.module.css";
import { refreshPending } from "../AdminNav";
import s from "../notices/review.module.css";
import { formatTime } from "../settings/formatTime";
import { useFail, useLoad } from "../useLoad";
import { InquiryDetail } from "./InquiryDetail";

const PAGE = 20;
const EMPTY: Record<InquiryStatus, string> = { OPEN: "새로 온 문의를 모두 봤어요", IN_PROGRESS: "처리 중으로 바꾼 문의가 여기에 모여요", DONE: "처리한 문의가 여기에 모여요" };

export const TypeLine = ({ type }: { type: InquiryType }) => <span className={s.type}><Icon name={type === "BUG" ? "alert" : "chat"} size={20} />{typeLabel(type)}</span>;

export function InquiryList({ type, status, onHandled }: { type: InquiryType | null; status: InquiryStatus; onHandled: () => Promise<void> }) {
  const [size, setSize] = useState(PAGE);
  const load = useCallback(() => getAdminInquiries(type, status, size), [type, status, size]);
  const { data, error, reload } = useLoad(load);
  const fail = useFail();
  const [selected, setSelected] = useState<string | null>(null);
  const [busy, setBusy] = useState(false);
  const items = data?.content;
  const picked = items?.find((it) => it.inquiry.id === selected);
  const shown = picked ?? items?.[0]; // 넓은 화면은 고르기 전에도 첫 건을 보인다. 휴대폰은 CSS로 목록만 보인다

  // 좁은 화면은 상세를 여는 동안 목록을 숨겨 스크롤을 잃는다. 열면 맨 위, 닫히면 보던 자리로 돌린다
  const listTop = useRef(0), opened = !!picked;
  useLayoutEffect(() => { if (matchMedia("(max-width: 960px)").matches) window.scrollTo(0, opened ? 0 : listTop.current); }, [opened]);

  // 실패하면 목록을 그대로 두어 적던 답변이 남는다
  async function run(work: () => Promise<unknown>, done: string) {
    setBusy(true);
    try {
      await work();
      toast(done);
      refreshPending();
      await Promise.all([reload(), onHandled()]);
    } catch (err) {
      const message = fail(err, "지금은 처리하지 못했어요. 잠시 뒤 다시 시도해 주세요.");
      if (message) toastError(message);
    }
    setBusy(false);
  }

  if (error) return <div className={s.empty} role="alert"><p>{error}</p><Button onClick={() => void reload()}>다시 시도하기</Button></div>;
  if (!items) return <p role="status">불러오고 있어요</p>;
  if (!shown) return <p className={s.empty}>{EMPTY[status]}</p>;
  return (
    <div className={picked ? `${s.split} ${s.picked}` : s.split}>
      <div className={s.side}>
        <ul className={s.list}>
          {items.map(({ inquiry: it }) => (
            <li key={it.id}>
              <button type="button" className={s.row} aria-current={it.id === shown.inquiry.id ? "true" : undefined} onClick={() => { listTop.current = window.scrollY; setSelected(it.id); }}>
                <TypeLine type={it.type} />
                <strong style={{ display: "-webkit-box", overflow: "hidden", WebkitLineClamp: 2, WebkitBoxOrient: "vertical", overflowWrap: "anywhere" }}>{it.content}</strong>
                <span className={s.summary}>{formatTime(it.createdAt)}</span>
              </button>
            </li>
          ))}
        </ul>
        {items.length < data.page.totalElements ? <Button onClick={() => setSize(size + PAGE)}>더 보기</Button> : null}
      </div>
      <div className={s.detail}>
        <button type="button" className={`${a.textButton} ${s.back}`} onClick={() => setSelected(null)}>목록으로</button>
        <InquiryDetail key={shown.inquiry.id} found={shown} busy={busy} run={run} />
      </div>
    </div>
  );
}
