"use client";

import Link from "next/link";
import { useSearchParams } from "next/navigation";
import { useEffect, useState } from "react";
import { Button } from "@/components/Button";
import { Skeleton, THREE } from "@/components/Skeleton";
import { LoadFailed } from "@/components/state/AppStates";
import { TextField } from "@/components/TextField";
import ui from "@/components/ui.module.css";
import { ApiError, getProfessors, type Professor } from "@/lib/api";
import a from "../../account.module.css";
import s from "./labs.module.css";

const PAGE = 20;
const PATH = "/graduate/labs";

/** 띄어 쓴 낱말이 이름이나 연구분야에 모두 들어 있는지 본다. */
function matches(p: Professor, query: string): boolean {
  const text = `${p.name} ${p.researchField}`.toLowerCase();
  return query.toLowerCase().split(/\s+/).every((word) => text.includes(word));
}

/** 연구실 찾기. 교수가 수백 명이라 한 번에 받아 화면에서 거른다. */
export default function LabsPage() {
  const params = useSearchParams();
  const [rows, setRows] = useState<Professor[] | null>(null);
  const [error, setError] = useState("");
  const [department, setDepartment] = useState(() => params.get("department") ?? "");
  const [query, setQuery] = useState(() => params.get("q") ?? "");
  const [shown, setShown] = useState(PAGE);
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
  }

  if (error) return <LoadFailed title="연구실을 불러오지 못했어요" desc={error} />;
  // 주소로 들어온 학과가 목록에 없어도 고른 값으로 보인다
  const departments = [...new Set([...(rows ?? []).flatMap((p) => p.departments), ...(department ? [department] : [])])].sort((x, y) => x.localeCompare(y, "ko"));
  const found = (rows ?? []).filter((p) => (!department || p.departments.includes(department)) && matches(p, query.trim()));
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
      <p className={s.count} role="status">{rows === null ? "찾고 있어요" : found.length > 0 ? `교수 ${found.length}명을 찾았어요` : ""}</p>
      {rows === null ? (
        <ul className={s.list} inert>{THREE.map((i) => <li key={i}><a><b><Skeleton w="6em" /></b><small><Skeleton w="50%" /></small><span className={s.field}><Skeleton w="80%" /></span></a></li>)}</ul>
      ) : rows.length === 0 ? (
        <p className={a.none}>연구실 정보를 모으고 있어요. 나중에 다시 열어 주세요.</p>
      ) : found.length === 0 ? (
        <>
          <p className={a.none}>맞는 연구실을 찾지 못했어요. 다른 낱말로 찾거나 학과를 바꿔 보세요.</p>
          <Button className={s.more} onClick={() => find("", "")}>모든 연구실 보기</Button>
        </>
      ) : (
        <>
          <ul className={s.list}>
            {found.slice(0, shown).map((p) => (
              <li key={p.id}>
                <Link href={`${PATH}/${p.id}`}>
                  <b>{p.name} {p.position}</b>
                  <small>{p.departments.join(", ")}</small>
                  {p.researchField ? <span className={s.field}>{p.researchField}</span> : null}
                </Link>
              </li>
            ))}
          </ul>
          {found.length > shown ? <Button className={s.more} onClick={() => setShown(shown + PAGE)}>{Math.min(PAGE, found.length - shown)}명 더 보기</Button> : null}
        </>
      )}
    </div>
  );
}
