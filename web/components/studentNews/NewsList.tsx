"use client";

import Link from "next/link";
import { Chip } from "@/components/Chip";
import { Icon } from "@/components/Icon";
import { Skeleton, THREE, Waiting } from "@/components/Skeleton";
import { SectionFailed } from "@/components/state/AppStates";
import ui from "@/components/ui.module.css";
import { getStudentNewsList, type StudentNews, type StudentNewsKind } from "@/lib/api";
import { useMaybeMe } from "@/lib/me";
import { KINDS, NEWS, splitNews } from "@/lib/studentNews";
import { useLoad } from "@/lib/useLoad";
import { NewsCell } from "./NewsCell";
import s from "./studentNews.module.css";

const Group = ({ title, list }: { title: string; list: StudentNews[] }) => list.length ? (
  <section className={s.group}><h2>{title}</h2><ul className={s.grid}>{list.map((it) => <li key={it.id}><NewsCell news={it} /></li>)}</ul></section>
) : null;

function Found({ kind }: { kind: StudentNewsKind | null }) {
  const { value, error, retry } = useLoad(getStudentNewsList);
  if (error) return <SectionFailed message={`학생 소식을 불러오지 못했어요. ${error}`} onRetry={retry} />;
  if (!value) return <Waiting><div className={s.group}><h2><Skeleton w="7em" /></h2><ul className={s.grid}>{THREE.map((i) => <li key={i}><div className={s.poster} /><Skeleton w="70%" style={{ marginTop: 12 }} /></li>)}</ul></div></Waiting>;
  const { now, soon } = splitNews(kind ? value.filter((it) => it.kind === kind) : value);
  if (now.length || soon.length) return <><Group title="지금 하고 있어요" list={now} /><Group title="곧 해요" list={soon} /></>;
  return <div className={s.blank} role="status">{kind ? <><b>새 소식이 올라오면 여기에 보여요</b><p>다른 종류를 골라 볼 수도 있어요.</p></> : <><b>학생 소식을 올려 보세요</b><p>공연, 전시, 대회를 학교 학생에게 알릴 수 있어요.</p></>}</div>;
}

/** 공지 화면의 학생 소식. 올린 학생의 이름이 보여서 로그인한 학생만 본다 */
export function NewsList({ kind, onKind }: { kind: StudentNewsKind | null; onKind: (kind: StudentNewsKind | null) => void }) {
  const me = useMaybeMe();
  if (!me) return <div className={s.blank}><b>로그인하면 학생 소식을 볼 수 있어요</b><p>학생과 동아리, 학생회가 여는 공연, 전시, 대회를 알려 드려요.</p><Link href="/login" className={`${ui.btn} ${ui.danger}`}>로그인하기</Link></div>;
  return (
    <>
      <div className={s.chips} role="group" aria-label="종류 고르기">
        <Chip selected={!kind} onClick={() => onKind(null)}>모두</Chip>
        {KINDS.map((it) => <Chip key={it.value} selected={kind === it.value} onClick={() => onKind(it.value)}>{it.label}</Chip>)}
      </div>
      <Found kind={kind} />
      <Link href={`${NEWS}/new`} className={s.fab}><Icon name="plus" size={22} />소식 올리기</Link>
    </>
  );
}
