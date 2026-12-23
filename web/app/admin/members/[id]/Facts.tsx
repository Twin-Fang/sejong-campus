import s from "../members.module.css";

/** 이름과 값의 묶음. 값이 비어 있으면 줄표를 둔다. */
export function Facts({ items }: { items: [string, string | number | null | undefined][] }) {
  return <dl className={s.facts}>{items.map(([name, value]) => <div key={name}><dt>{name}</dt><dd>{value === null || value === undefined || value === "" ? "–" : value}</dd></div>)}</dl>;
}
