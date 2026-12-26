"use client";

import Link from "next/link";
import { useRouter, useSearchParams } from "next/navigation";
import { Suspense, useCallback, useState } from "react";
import { BackLink } from "@/components/BackLink";
import { Button } from "@/components/Button";
import { Chip } from "@/components/Chip";
import c from "@/components/community/community.module.css";
import e from "@/components/exam/exam.module.css";
import { Icon } from "@/components/Icon";
import s from "@/components/review/review.module.css";
import { CourseRowsSkeleton } from "@/components/review/ReviewSkeleton";
import { SectionFailed } from "@/components/state/AppStates";
import { NewsList } from "@/components/studentNews/NewsList";
import n from "@/components/studentNews/studentNews.module.css";
import ui from "@/components/ui.module.css";
import { getNotices, type DocumentCard } from "@/lib/api";
import { reasonOf } from "@/lib/community";
import { INTERESTS, interestIcon } from "@/lib/interests";
import { useMaybeMe } from "@/lib/me";
import { leftLabel } from "@/lib/notice";
import { localDate } from "@/lib/saves";
import { KINDS, MY_NEWS, NEWS, NEWS_LIST } from "@/lib/studentNews";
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
function SchoolNotices({ asked }: { asked: string | null }) {
  const router = useRouter(), category = asked && interestIcon(asked) ? asked : null;
  const pick = (code: string | null) => router.replace(code ? `/notices?category=${code}` : "/notices", { scroll: false });
  return (
    <>
      <p className={`${e.views} ${e.kinds}`} role="group" aria-label="분야 고르기">
        <Chip selected={!category} onClick={() => pick(null)}>전체</Chip>
        {INTERESTS.map(({ code, label }) => <Chip key={code} selected={category === code} onClick={() => pick(code)}>{label}</Chip>)}
      </p>
      <NoticeList key={category} category={category} />
    </>
  );
}

/** 학교 공지와 학생 소식을 나눠 본다. 어느 쪽인지와 고른 종류는 주소에 남는다 */
function Notices() {
  const router = useRouter(), query = useSearchParams(), me = useMaybeMe(), student = query.get("tab") === "student", kind = KINDS.find((it) => it.value === query.get("kind"))?.value ?? null;
  return (
    <div className={n.page}>
      <BackLink className={`${s.back} hit`} />
      <div className={n.top}>
        <h1>공지</h1>
        {student && me ? <div><Link href={MY_NEWS} className={ui.btn}>내가 올린 소식</Link><Link href={`${NEWS}/new`} className={`${ui.btn} ${ui.danger} ${n.wide}`}><Icon name="plus" size={18} />소식 올리기</Link></div> : null}
      </div>
      <div className={`${c.seg} ${n.seg}`} role="group" aria-label="공지 나누기">
        <button type="button" aria-pressed={!student} onClick={() => router.replace("/notices", { scroll: false })}>학교 공지</button>
        <button type="button" aria-pressed={student} onClick={() => router.replace(NEWS_LIST, { scroll: false })}>학생 소식</button>
      </div>
      {student ? <NewsList kind={kind} onKind={(next) => router.replace(next ? `${NEWS_LIST}&kind=${next}` : NEWS_LIST, { scroll: false })} /> : <SchoolNotices asked={query.get("category")} />}
    </div>
  );
}

export default function NoticesPage() {
  return <Suspense><Notices /></Suspense>;
}
