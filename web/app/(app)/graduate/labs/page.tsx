"use client";

import Link from "next/link";
import { useSearchParams } from "next/navigation";
import { useEffect, useState } from "react";
import { Button } from "@/components/Button";
import { Skeleton, THREE } from "@/components/Skeleton";
import { LoadFailed } from "@/components/state/AppStates";
import { TextField } from "@/components/TextField";
import ui from "@/components/ui.module.css";
import { ApiError, getProfessors, getSimilarProfessorIds, type Professor } from "@/lib/api";
import { searchMatcher } from "@/lib/searchText";
import a from "../../account.module.css";
import s from "./labs.module.css";

const PAGE = 20;
const PATH = "/graduate/labs";

// 다 적을 때까지 잠깐 기다렸다가 묻는다. 답이 늦으면 못 찾았다는 안내를 더 미루지 않는다
const TYPING = 400, GIVE_UP = 5000;

/** 연구분야의 뜻이 검색어와 가까운 교수의 id. 답을 기다리는 동안은 null이고, 받지 못하면 비어 있다. */
function useSimilar(query: string): string[] | null {
  const [found, setFound] = useState<{ query: string; ids: string[] }>({ query: "", ids: [] });
  useEffect(() => {
    if (!query) return;
    let alive = true;
    const show = (ids: string[]) => { clearTimeout(waiting); if (alive) setFound({ query, ids }); };
    // 글자로 찾은 결과가 이미 보이므로 실패는 알리지 않는다
    const asking = setTimeout(() => getSimilarProfessorIds(query).then(show, () => show([])), TYPING);
    const waiting = setTimeout(() => show([]), TYPING + GIVE_UP);
    return () => { alive = false; clearTimeout(asking); clearTimeout(waiting); };
  }, [query]);
  return !query ? [] : found.query === query ? found.ids : null;
}

function Professors({ rows, shown, onMore }: { rows: Professor[]; shown: number; onMore: () => void }) {
  return (
    <>
      <ul className={s.list}>
        {rows.slice(0, shown).map((p) => (
          <li key={p.id}>
            <Link href={`${PATH}/${p.id}`}>
              <b>{p.name} {p.position}</b>
              <small>{p.departments.join(", ")}</small>
              {p.researchField ? <span className={s.field}>{p.researchField}</span> : null}
            </Link>
          </li>
        ))}
      </ul>
      {rows.length > shown ? <Button className={s.more} onClick={onMore}>{Math.min(PAGE, rows.length - shown)}명 더 보기</Button> : null}
    </>
  );
}

/** 연구실 찾기. 교수가 수백 명이라 한 번에 받아 화면에서 거르고, 뜻이 비슷한 교수는 서버에 물어 아래에 더한다. */
export default function LabsPage() {
  const params = useSearchParams();
  const [rows, setRows] = useState<Professor[] | null>(null);
  const [error, setError] = useState("");
  const [department, setDepartment] = useState(() => params.get("department") ?? "");
  const [query, setQuery] = useState(() => params.get("q") ?? "");
  const [shown, setShown] = useState(PAGE), [similarShown, setSimilarShown] = useState(PAGE);
  const similar = useSimilar(query.trim());
  useEffect(() => {
    getProfessors().then(setRows, (err) => setError(err instanceof ApiError ? err.message : "잠시 뒤 다시 시도해 주세요."));
  }, []);
  // 상세에서 뒤로 와도 찾던 조건이 남게 주소에 적는다. 뒤로 가기가 늘지 않게 기록은 바꾸기만 한다
  useEffect(() => {
    if (location.pathname !== PATH) return; // 다른 화면으로 넘어가는 중이다
    const next = new URLSearchParams({ ...(department && { department }), ...(query.trim() && { q: query.trim() }) }).toString();
    if (location.search.slice(1) !== next) history.replaceState(null, "", next ? `${PATH}?${next}` : PATH);
  }, [department, query]);

  function find(nextDepartment: string, nextQuery: string) {
    setDepartment(nextDepartment);
    setQuery(nextQuery);
    setShown(PAGE);
    setSimilarShown(PAGE);
  }

  if (error) return <LoadFailed title="연구실을 불러오지 못했어요" desc={error} />;
  // 주소로 들어온 학과가 목록에 없어도 고른 값으로 보인다
  const departments = [...new Set([...(rows ?? []).flatMap((p) => p.departments), ...(department ? [department] : [])])].sort((x, y) => x.localeCompare(y, "ko"));
  const inDepartment = (rows ?? []).filter((p) => !department || p.departments.includes(department));
  const matches = searchMatcher(query), found = inDepartment.filter((p) => matches(p.name, p.researchField));
  const close = (similar ?? []).flatMap((id) => inDepartment.filter((p) => p.id === id && !found.includes(p)));
  return (
    <div className={a.page}>
      <h1>연구실 찾기</h1>
      <p className={a.sub}>학과 교수진 페이지에 올라온 정보를 모았어요.</p>
      <div className={s.find}>
        <label className={ui.field}>
          학과
          <select value={department} onChange={(e) => find(e.target.value, query)}>
            <option value="">모든 학과</option>
            {departments.map((d) => <option key={d}>{d}</option>)}
          </select>
        </label>
        <TextField label="연구분야나 교수 이름" type="search" placeholder="예: 인공지능" maxLength={40} autoComplete="off" value={query} onChange={(e) => find(department, e.target.value)} />
      </div>
      <p className={s.count} role="status">{rows === null || (rows.length && !found.length && !similar) ? "찾고 있어요" : found.length ? `교수 ${found.length}명을 찾았어요` : close.length ? `대신 연구분야가 비슷한 교수 ${close.length}명을 찾았어요` : ""}</p>
      {rows === null ? (
        <ul className={s.list} inert>{THREE.map((i) => <li key={i}><a><b><Skeleton w="6em" /></b><small><Skeleton w="50%" /></small><span className={s.field}><Skeleton w="80%" /></span></a></li>)}</ul>
      ) : rows.length === 0 ? (
        <p className={a.none}>연구실 정보를 모으고 있어요. 나중에 다시 열어 주세요.</p>
      ) : !found.length && !close.length ? similar && (
        <>
          <p className={a.none}>맞는 연구실을 찾지 못했어요. 다른 낱말로 찾거나 학과를 바꿔 보세요.</p>
          <Button className={s.more} onClick={() => find("", "")}>모든 연구실 보기</Button>
        </>
      ) : (
        <>
          {found.length ? <Professors rows={found} shown={shown} onMore={() => setShown(shown + PAGE)} /> : null}
          {found.length && close.length ? <h2 className={s.count}>연구분야가 비슷한 교수도 {close.length}명 있어요</h2> : null}
          {close.length ? <Professors rows={close} shown={similarShown} onMore={() => setSimilarShown(similarShown + PAGE)} /> : null}
        </>
      )}
    </div>
  );
}
