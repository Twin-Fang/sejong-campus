"use client";

import Link from "next/link";
import { useEffect, useState } from "react";
import h from "@/app/(app)/home.module.css";
import { getStudentNewsList, type StudentNews } from "@/lib/api";
import { NEWS_LIST } from "@/lib/studentNews";
import { NewsCell } from "./NewsCell";
import s from "./studentNews.module.css";

const FIRST = 6;

/** 홈의 포스터 줄. 보일 소식이 없거나 받지 못하면 줄도 두지 않는다 */
export function HomeNews() {
  const [list, setList] = useState<StudentNews[]>([]);
  useEffect(() => { getStudentNewsList().then(setList, () => {}); }, []);
  if (!list.length) return null;
  return (
    <section className={h.sec} id="student-news">
      <h2>학생 소식<Link href={NEWS_LIST}>모두 보기</Link></h2>
      <ul className={s.rail}>{list.slice(0, FIRST).map((it) => <li key={it.id}><NewsCell news={it} /></li>)}</ul>
    </section>
  );
}
