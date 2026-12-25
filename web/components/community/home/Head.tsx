import Link from "next/link";
import { Icon } from "@/components/Icon";
import h from "./home.module.css";

/** 구역의 제목. 줄 전체를 누르면 그 구역의 전체 화면으로 간다. */
export function Head({ title, more, href, desc }: { title: string; more: string; href: string; desc?: string }) {
  return (
    <header className={h.head}>
      <h2><Link href={href}>{title}<span><span>{more}</span><Icon name="next" size={16} /></span></Link></h2>
      {desc ? <p>{desc}</p> : null}
    </header>
  );
}
