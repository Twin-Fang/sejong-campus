"use client";

import Link from "next/link";
import { useRouter, useSearchParams } from "next/navigation";
import { Suspense, useCallback, useState } from "react";
import { BackLink } from "@/components/BackLink";
import { Button } from "@/components/Button";
import { Chip } from "@/components/Chip";
import e from "@/components/exam/exam.module.css";
import s from "@/components/review/review.module.css";
import { CourseRowsSkeleton } from "@/components/review/ReviewSkeleton";
import { SectionFailed } from "@/components/state/AppStates";
import { getNotices, type DocumentCard } from "@/lib/api";
import { reasonOf } from "@/lib/community";
import { INTERESTS, interestIcon } from "@/lib/interests";
import { leftLabel } from "@/lib/notice";
import { localDate } from "@/lib/saves";
import { toastError } from "@/lib/toast";
import { useLoad } from "@/lib/useLoad";

/** 한 분야의 공지. 분야가 바뀌면 새로 그린다 */
function NoticeList({ category }: { category: string | null }) {
  const { value: first, error, retry } = useLoad(useCallback(() => getNotices(category, 0), [category]));
  const [rest, setRest] = useState<DocumentCard[]>([]), [pages, setPages] = useState(1), [busy, setBusy] = useState(false);
  const [today] = useState(() => localDate());

  async function more() {
    setBusy(true);
    try {
      const { content } = await getNotices(category, pages);
      setRest([...rest, ...content]);
      setPages(pages + 1);
    } catch (err) {
      toastError(`공지를 더 불러오지 못했어요. ${reasonOf(err)}`);
    } finally {
      setBusy(false);
    }
  }
  if (error) return <SectionFailed message={`공지를 불러오지 못했어요. ${error}`} onRetry={retry} />;
  if (!first) return <CourseRowsSkeleton />;
  if (!first.content.length) return <p className={s.count} role="status">새 공지가 올라오면 여기에 보여 드릴게요.</p>;
  return (
    <>
      <ul className={s.list}>
        {[...first.content, ...rest].map((it) => (
          <li key={it.id}>
            <Link className={s.course} href={`/notices/${it.id}`}>
              <span><b>{it.title}</b><small>{it.organization}{it.status !== "CURRENT" || it.applyEnd ? ` · ${leftLabel(it.applyEnd, today, it.status)}` : ""}</small></span>
            </Link>
          </li>
        ))}
      </ul>
      {pages < first.page.totalPages ? <Button variant="link" disabled={busy} onClick={() => void more()}>더 보기</Button> : null}
    </>
  );
}

/** 모은 공지 전체. 앱의 공지 화면에서 "전체"와 같다. 고른 분야는 주소에 남아 공지를 보고 돌아와도 그대로다. */
function Notices() {
  const router = useRouter(), asked = useSearchParams().get("category");
  const category = asked && interestIcon(asked) ? asked : null;
  const pick = (code: string | null) => router.replace(code ? `/notices?category=${code}` : "/notices", { scroll: false });
  return (
    <div className={s.page}>
      <BackLink className={`${s.back} hit`} />
      <h1>공지</h1>
      <p className={`${e.views} ${e.kinds}`} role="group" aria-label="분야 고르기">
        <Chip selected={!category} onClick={() => pick(null)}>전체</Chip>
        {INTERESTS.map(({ code, label }) => <Chip key={code} selected={category === code} onClick={() => pick(code)}>{label}</Chip>)}
      </p>
      <NoticeList key={category} category={category} />
    </div>
  );
}

export default function NoticesPage() {
  return <Suspense><Notices /></Suspense>;
}
