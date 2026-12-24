"use client";

import { useRouter } from "next/navigation";
import { useCallback, useEffect, useLayoutEffect, useRef, useState } from "react";
import { Chip } from "@/components/Chip";
import { Button } from "@/components/Button";
import { ApiError, getNoticeReviews, putNoticeCorrection, putNoticeReviewStatus, type NoticeReview, type NoticeReviewPage, type ReviewStatus } from "@/lib/api";
import { interestLabel } from "@/lib/interests";
import { toast, toastError } from "@/lib/toast";
import a from "../admin.module.css";
import { setOpenCount, useOpenCount } from "../AdminNav";
import { day, period, TypeLine } from "./labels";
import { ReviewDetail, type ReviewActions } from "./ReviewDetail";
import s from "./review.module.css";

const PAGE = 20;
const TABS: [ReviewStatus, string, string][] = [
  ["OPEN", "미처리", "확인할 공지를 모두 봤어요"],
  ["FIXED", "수정함", "공지를 고치면 여기에 모여요"],
  ["DISMISSED", "문제없음", "문제없음으로 둔 공지가 여기에 모여요"],
];

function summary(r: NoticeReview) {
  const x = r.notices[0];
  if (r.type === "SCHEDULE_CONFLICT") return `게시판 ${r.notices.length}곳의 신청 기간이 달라요`;
  if (r.status !== "OPEN" || !r.suggestion) return `${interestLabel(x.category)} · ${period(x.applyStart, x.applyEnd)}`;
  if (r.type === "CATEGORY") return `${interestLabel(x.category)} → ${interestLabel(r.suggestion.category)}`;
  const [label, from, to] = x.applyEnd !== r.suggestion.applyEnd ? ["마감", x.applyEnd, r.suggestion.applyEnd] : ["시작", x.applyStart, r.suggestion.applyStart];
  return `${label} ${from ? day(from) : "없음"} → ${to ? day(to) : "없음"}`;
}

export default function NoticeReviewsPage() {
  const router = useRouter();
  const [tab, setTab] = useState<ReviewStatus>("OPEN");
  const [size, setSize] = useState(PAGE);
  const [data, setData] = useState<(NoticeReviewPage & { status: ReviewStatus }) | null>(null);
  const [error, setError] = useState("");
  const [selected, setSelected] = useState<string | null>(null);
  const [fixed, setFixed] = useState<string[]>([]); // "건 id:공지 id". 일정 차이 건에서 이번에 고친 곳
  const [busy, setBusy] = useState(false);
  const [version, setVersion] = useState(0);
  const openCount = useOpenCount();

  // 401이면 로그인으로 보내고, 아니면 화면에 보일 글을 돌려준다
  const fail = useCallback((err: unknown) => {
    if (err instanceof ApiError && err.status === 401) { router.replace("/admin/login"); return ""; }
    return err instanceof ApiError ? err.message : "지금은 처리하지 못했어요. 잠시 뒤 다시 시도해 주세요.";
  }, [router]);

  useEffect(() => {
    let stale = false; // 탭을 빨리 바꾸면 앞 탭의 늦은 응답은 버린다
    getNoticeReviews(tab, size).then(
      (next) => {
        if (stale) return;
        setData({ ...next, status: tab });
        setError("");
        if (tab === "OPEN") setOpenCount(next.page.totalElements);
      },
      (err) => { if (!stale) setError(fail(err)); },
    ).finally(() => { if (!stale) setBusy(false); });
    return () => { stale = true; };
  }, [tab, size, version, fail]);

  const reload = () => setVersion((v) => v + 1);
  const items = data?.status === tab ? data.content : null;
  const picked = items?.find((r) => r.id === selected);
  const shown = picked ?? items?.[0]; // 넓은 화면은 고르기 전에도 첫 건을 보인다. 휴대폰은 CSS로 목록만 보인다

  // 좁은 화면은 상세를 여는 동안 목록을 숨겨 스크롤을 잃는다. 열면 맨 위, 닫히면(목록으로·처리 완료) 보던 자리로 돌린다
  const listTop = useRef(0), opened = !!picked;
  useLayoutEffect(() => { if (matchMedia("(max-width: 960px)").matches) window.scrollTo(0, opened ? 0 : listTop.current); }, [opened]);

  async function run(work: () => Promise<unknown>, done: string) {
    setBusy(true);
    try {
      await work();
      toast(done);
      return true;
    } catch (err) {
      const message = fail(err);
      if (message) toastError(message);
      return false;
    } finally {
      // 한 공지에 건이 둘일 수 있어, 고친 값을 다시 받아야 다른 건이 옛 값으로 덮지 않는다.
      // 버튼은 새 목록을 받은 뒤에 풀어 옛 건을 다시 누르지 못하게 한다
      reload();
    }
  }

  const actions = (r: NoticeReview): ReviewActions => ({
    busy,
    correct: (noticeId, value, close) =>
      run(async () => {
        await putNoticeCorrection(noticeId, value);
        if (close) await putNoticeReviewStatus(r.id, "FIXED");
        else setFixed((now) => [...now, `${r.id}:${noticeId}`]);
      }, close ? "고쳤어요" : "저장했어요"),
    setStatus: (status) => void run(() => putNoticeReviewStatus(r.id, status), status === "FIXED" ? "고쳤어요" : "문제없음으로 뒀어요"),
  });

  return (
    <>
      <h1 className={a.title}>{openCount === null ? "의심 공지" : openCount ? `확인할 공지가 ${openCount}건 있어요` : "모두 확인했어요"}</h1>
      <div className={`${a.chips} ${s.tabs}`}>
        {TABS.map(([status, label]) => (
          <Chip key={status} selected={tab === status}
            onClick={() => { setTab(status); setSize(PAGE); setSelected(null); }}>
            {label}{status === "OPEN" && openCount ? ` ${openCount}` : ""}
          </Chip>
        ))}
      </div>
      {error ? (
        <div className={s.empty} role="alert"><p>{error}</p><Button onClick={reload}>다시 시도하기</Button></div>
      ) : !items ? (
        <p role="status">불러오고 있어요</p>
      ) : !shown ? (
        <p className={s.empty}>{TABS.find(([status]) => status === tab)![2]}</p>
      ) : (
        <div className={picked ? `${s.split} ${s.picked}` : s.split}>
          <div className={s.side}>
            <ul className={s.list}>
              {items.map((r) => (
                <li key={r.id}>
                  <button type="button" className={s.row} aria-current={r.id === shown.id ? "true" : undefined} onClick={() => { listTop.current = window.scrollY; setSelected(r.id); }}>
                    <TypeLine type={r.type} />
                    <strong>{r.notices[0].title}</strong>
                    <span className={s.summary}>{summary(r)}</span>
                  </button>
                </li>
              ))}
            </ul>
            {items.length < data!.page.totalElements ? <Button onClick={() => setSize(size + PAGE)}>더 보기</Button> : null}
          </div>
          <div className={s.detail}>
            <button type="button" className={`${a.textButton} ${s.back}`} onClick={() => setSelected(null)}>목록으로</button>
            <ReviewDetail key={shown.id} review={shown} actions={actions(shown)}
              fixed={new Set(fixed.filter((k) => k.startsWith(`${shown.id}:`)).map((k) => k.slice(shown.id.length + 1)))} />
          </div>
        </div>
      )}
    </>
  );
}
