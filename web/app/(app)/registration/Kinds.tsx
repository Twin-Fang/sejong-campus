import { useState } from "react";
import s from "./practice.module.css";

const KINDS = ["-선택-", "관심과목검색", "주전공강좌 검색", "복수전공강좌 검색", "부전공강좌 검색", "학수번호 검색", "교과목명 검색", "강의교수 검색", "학석사연계강좌 검색", "타학과강좌 검색", "연계전공 검색"];
const CURRENT = "관심과목검색";

/** 검색구분. 펼쳐 볼 수만 있고 고를 수는 없어서 읽기와 초점에서 뺀다 */
export function Kinds({ className = "" }: { className?: string }) {
  const [open, setOpen] = useState(false);
  return (
    <div aria-hidden="true" className={`${s.field} ${s.select} ${s.white} ${s.required} ${className}`} onClick={() => setOpen(!open)} onMouseLeave={() => setOpen(false)}>
      {CURRENT}
      {open ? <ul className={s.kinds}>{KINDS.map((it) => <li key={it} data-on={it === CURRENT || undefined}>{it}</li>)}</ul> : null}
    </div>
  );
}
