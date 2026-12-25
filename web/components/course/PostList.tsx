"use client";

import { useEffect, useState } from "react";
import { BackLink } from "@/components/BackLink";
import c from "@/components/community/community.module.css";
import { getEcampusPosts, readEcampusPosts, type EcampusPost, type EcampusPostKind } from "@/lib/api";
import { attempt } from "@/lib/community";
import { COURSES } from "@/lib/ecampus";
import { toast } from "@/lib/toast";
import { CourseFailed } from "./CourseFailed";
import { CourseSkeleton } from "./CourseSkeleton";
import { PostRow } from "./PostRow";
import s from "./course.module.css";

const PAGE = 20;

/** 과목의 공지나 자료를 모두 보는 화면 */
export function PostList({ courseId, kind }: { courseId: string; kind: EcampusPostKind }) {
  const [rows, setRows] = useState<EcampusPost[] | null>(null), [total, setTotal] = useState(0), [pages, setPages] = useState(1), [error, setError] = useState<unknown>(null), [busy, setBusy] = useState(false);
  const label = kind === "NOTICE" ? "공지" : "자료";
  useEffect(() => {
    let alive = true;
    getEcampusPosts(courseId, kind, 0).then((found) => { if (alive) { setRows(found.content); setTotal(found.page.totalElements); } }, (err) => { if (alive) setError(err); });
    return () => { alive = false; };
  }, [courseId, kind]);
  if (error) return <CourseFailed error={error} title="과목을 찾지 못했어요" />;
  if (!rows) return <CourseSkeleton />;
  async function run(action: () => Promise<unknown>) {
    setBusy(true);
    await attempt(action);
    setBusy(false);
  }
  const more = () => run(async () => {
    const next = await getEcampusPosts(courseId, kind, pages);
    // 보는 동안 새 글이 올라오면 앞의 글이 다음 쪽에 한 번 더 온다
    setRows((now) => [...now!, ...next.content.filter((it) => !now!.some((old) => old.id === it.id))]);
    setPages(pages + 1);
  });
  const readAll = () => run(async () => { await readEcampusPosts(courseId, kind); setRows((now) => now!.map((it) => ({ ...it, unread: false }))); toast("모두 읽은 것으로 표시했어요"); });
  return (
    <div className={`${s.page} ${s.narrow}`}>
      <BackLink className={`${c.back} hit`} home={`${COURSES}/${courseId}`} />
      <div className={s.sub}><h1>{label}</h1>{rows.some((it) => it.unread) ? <button type="button" disabled={busy} onClick={() => void readAll()}>모두 읽었어요</button> : null}</div>
      {rows.length ? <ul className={s.rows}>{rows.map((it) => <li key={it.id}><PostRow post={it} /></li>)}</ul> : <p className={s.none}>{label}가 올라오면 여기에 보여요.</p>}
      {pages * PAGE < total ? <button type="button" className={s.more} disabled={busy} onClick={() => void more()}>{total - pages * PAGE}개 더 보기</button> : null}
    </div>
  );
}
