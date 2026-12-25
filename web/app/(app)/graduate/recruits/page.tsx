"use client";

import Link from "next/link";
import { useRouter, useSearchParams } from "next/navigation";
import { Suspense, useEffect, useState } from "react";
import { Button } from "@/components/Button";
import { Chip } from "@/components/Chip";
import c from "@/components/community/community.module.css";
import { Icon } from "@/components/Icon";
import { LabPostRow } from "@/components/labpost/LabPostRow";
import s from "@/components/labpost/labpost.module.css";
import m from "@/components/market/market.module.css";
import { SimilarPosts, useSimilar } from "@/components/Similar";
import { Skeleton, THREE } from "@/components/Skeleton";
import { SectionFailed } from "@/components/state/AppStates";
import ui from "@/components/ui.module.css";
import { getLabPosts, getProfessors, getSimilarLabPosts, type LabPost, type LabPostFilter, type PageOf, type Professor } from "@/lib/api";
import { attempt, reasonOf } from "@/lib/community";
import { RECRUITS, TARGETS, TYPES } from "@/lib/labpost";

/** 고른 조건이 바뀌면 key로 새로 그린다 */
function Posts({ filter }: { filter: LabPostFilter }) {
  const [found, setFound] = useState<PageOf<LabPost> | null>(null);
  const [error, setError] = useState(""), [pages, setPages] = useState(1), [loading, setLoading] = useState(false);
  const similar = useSimilar(filter.query, (query) => getSimilarLabPosts({ ...filter, query }));
  useEffect(() => {
    let alive = true;
    getLabPosts(filter, 0).then((page) => { if (alive) setFound(page); }, (err) => { if (alive) setError(reasonOf(err)); });
    return () => { alive = false; };
    // eslint-disable-next-line react-hooks/exhaustive-deps -- filter는 그릴 때마다 새 객체고, 값이 바뀌면 key가 바뀐다
  }, []);
  async function more() {
    setLoading(true);
    await attempt(async () => {
      const next = await getLabPosts(filter, pages);
      setFound((now) => ({ ...next, content: [...(now?.content ?? []), ...next.content.filter((it) => !now?.content.some((old) => old.id === it.id))] }));
      setPages(pages + 1);
    });
    setLoading(false);
  }
  if (error) return <SectionFailed className={c.none} message={`글을 불러오지 못했어요. ${error}`} />;
  if (!found || (!found.content.length && !similar)) return <ul className={c.rows} inert>{THREE.map((i) => <li key={i}><div className={c.row}><strong><Skeleton w="60%" /></strong><p><Skeleton w="40%" /></p><span className={c.meta}><Skeleton w="45%" /></span></div></li>)}</ul>;
  if (!found.content.length && !similar?.length) return <p className={c.none}>{Object.values(filter).some(Boolean) ? "맞는 글을 찾지 못했어요. 고른 조건을 바꿔 보세요." : "아직 올라온 글이 없어요. 첫 모집 글을 올려 보세요."}</p>;
  const rowsOf = (posts: LabPost[]) => <ul className={c.rows}>{posts.map((it) => <LabPostRow key={it.id} post={it} />)}</ul>;
  return (
    <>
      {rowsOf(found.content)}
      {pages * 20 < found.page.totalElements ? <div className={c.more}><Button disabled={loading} onClick={more}>글 더 보기</Button></div> : null}
      <SimilarPosts items={similar ?? []} alone={!found.content.length}>{rowsOf}</SimilarPosts>
    </>
  );
}

function Recruits() {
  const params = useSearchParams(), router = useRouter();
  const [professors, setProfessors] = useState<Professor[]>([]);
  useEffect(() => { void attempt(() => getProfessors().then(setProfessors)); }, []);
  // 주소는 누구나 고칠 수 있어 아는 값만 쓴다
  const filter: LabPostFilter = {
    query: params.get("q") ?? "", department: params.get("department") ?? "", professorKey: params.get("lab") ?? "", openOnly: params.get("open") === "1",
    target: TARGETS.find((it) => it.value === params.get("target"))?.value ?? "", type: TYPES.find((it) => it.value === params.get("type"))?.value ?? "",
  };
  function show(change: Partial<LabPostFilter>) {
    const { query, department, target, type, professorKey, openOnly } = { ...filter, ...change };
    const next = new URLSearchParams(Object.entries({ q: query, department, target, type, lab: professorKey, open: openOnly ? "1" : "" }).filter(([, value]) => value));
    router.replace(next.size ? `${RECRUITS}?${next}` : RECRUITS, { scroll: false });
  }
  function search(e: React.FormEvent<HTMLFormElement>) {
    e.preventDefault();
    show({ query: String(new FormData(e.currentTarget).get("q")).trim() });
  }
  // 주소로 들어온 학과가 목록에 없어도 고른 값으로 보인다
  const departments = [...new Set([...professors.flatMap((p) => p.departments), ...(filter.department ? [filter.department] : [])])].sort((x, y) => x.localeCompare(y, "ko"));
  const lab = professors.find((p) => p.id === filter.professorKey);
  return (
    <div className={m.page}>
      <header className={c.head}>
        <h1>연구실 모집</h1>
        <Link href={filter.professorKey ? `${RECRUITS}/write?lab=${encodeURIComponent(filter.professorKey)}` : `${RECRUITS}/write`} className={c.write}><Icon name="pen" size={20} />글쓰기</Link>
      </header>
      <p className={m.about}>연구생을 찾는 연구실과 연구실 소식을 모아 봐요.</p>
      <form className={c.search} role="search" onSubmit={search}><input key={filter.query} name="q" type="search" defaultValue={filter.query} maxLength={100} aria-label="찾을 연구분야, 교수, 학과" placeholder="연구분야나 교수 이름으로 찾아보세요" /><Button type="submit">검색하기</Button></form>
      <div className={s.filters}>
        <label className={ui.field}>학과
          <select value={filter.department} onChange={(e) => show({ department: e.target.value })}><option value="">모든 학과</option>{departments.map((d) => <option key={d}>{d}</option>)}</select>
        </label>
        <label className={ui.field}>모집 대상
          <select value={filter.target} onChange={(e) => show({ target: e.target.value as LabPostFilter["target"] })}><option value="">모든 대상</option>{TARGETS.map((it) => <option key={it.value} value={it.value}>{it.label}</option>)}</select>
        </label>
        <label className={ui.field}>글 종류
          <select value={filter.type} onChange={(e) => show({ type: e.target.value as LabPostFilter["type"] })}><option value="">모든 글</option>{TYPES.map((it) => <option key={it.value} value={it.value}>{it.label}</option>)}</select>
        </label>
      </div>
      <div className={m.picks}>
        <Chip selected={filter.openOnly} onClick={() => show({ openOnly: !filter.openOnly })}>모집 중만 보기</Chip>
        {filter.professorKey ? <Chip onClick={() => show({ professorKey: "" })}>{lab ? `${lab.name} 교수 연구실` : "고른 연구실"} 글만 보고 있어요 · 모두 보기</Chip> : null}
      </div>
      <Posts key={JSON.stringify(filter)} filter={filter} />
    </div>
  );
}

// 고른 조건을 주소에 두어, 글을 보고 뒤로 오면 보던 목록이 그대로다
export default function RecruitsPage() {
  return <Suspense><Recruits /></Suspense>;
}
