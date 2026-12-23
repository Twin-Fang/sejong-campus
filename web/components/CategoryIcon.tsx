import { interestIcon } from "@/lib/interests";

/** 분류 아이콘. 칸 없이 선으로만 그린다(globals.css의 .gi). 모르는 분류는 그리지 않는다. */
export function CategoryIcon({ code, className = "gi" }: { code: string; className?: string }) {
  const d = interestIcon(code);
  return d ? <svg className={className} viewBox="0 0 24 24" aria-hidden="true"><path d={d} pathLength={1} /></svg> : null;
}
