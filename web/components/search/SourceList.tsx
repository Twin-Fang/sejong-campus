import Link from "next/link";
import { SaveButton } from "@/components/SaveButton";
import { recordView, type SearchSource } from "@/lib/api";
import { interestLabel } from "@/lib/interests";
import s from "@/app/(app)/search/search.module.css";

export const sourceRowId = (rowKey: string, n: number) => `turn-${rowKey}-source-${n}`;

/** 출처 목록. 번호는 응답에 나온 순서다. 제목은 글자로만 넣는다. */
export function SourceList({ rowKey, sources, saved, on }: { rowKey: string; sources: SearchSource[]; saved: ReadonlySet<string>; on: number | null }) {
  return (
    <ol className={s.src}>
      {sources.map((src, i) => (
        <li key={src.sid} id={sourceRowId(rowKey, i + 1)} data-on={on === i + 1 ? "" : undefined}>
          <b>{i + 1}</b>
          {/* 우리 화면의 주소는 교내 식당 메뉴이거나 기능 안내다 */}
          {src.url.startsWith("/") ? <Link href={src.url}>{src.title}<small>{src.description} · {src.url === "/cafeteria" ? "메뉴 보기" : "화면 열기"}</small></Link> : (
            <a href={src.url} target="_blank" rel="noopener noreferrer" onClick={() => { if (src.documentId !== null) recordView(src.documentId); }}>
              {src.title}{src.status === "EXPIRED" ? <> <em>마감됐어요</em></> : null}
              <small>{src.documentId === null ? `${src.description} · 교수진 페이지 보기` : `${interestLabel(src.category)} · 원문 보기`}</small>
            </a>
          )}
          {src.documentId === null ? null : <SaveButton documentId={src.documentId} initial={saved.has(src.documentId)} />}
        </li>
      ))}
    </ol>
  );
}
