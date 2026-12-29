"use client";

import { useMediaQuery } from "@mantine/hooks";
import { useState } from "react";
import c from "@/components/community/community.module.css";
import { Icon } from "@/components/Icon";
import type { Meet } from "@/lib/api";
import s from "./meet.module.css";

const DAYS = 7;

/** 표에 보일 날짜. 넓은 화면은 모두 보이고, 휴대폰은 7일씩 넘긴다. nav는 넘기는 버튼이고 show는 그 날짜가 있는 쪽으로 간다 */
export function useWeeks(meet: Meet) {
  const wide = useMediaQuery("(min-width: 761px)", true, { getInitialValueInEffect: false }), [chosen, setPage] = useState(0), { dates } = meet;
  const show = (date: string) => setPage(Math.floor(dates.indexOf(date) / DAYS));
  if (wide || dates.length <= DAYS) return { table: meet, nav: null, show };
  // 만든 사람이 날짜를 줄이면 보던 쪽이 사라진다
  const last = Math.ceil(dates.length / DAYS) - 1, page = Math.min(chosen, last);
  const nav = (
    <div className={s.weeks}>
      <button type="button" className={c.iconButton} aria-label="앞의 날짜 보기" disabled={!page} onClick={() => setPage(page - 1)}><Icon name="left" /></button>
      <button type="button" className={c.iconButton} aria-label="뒤의 날짜 보기" disabled={page === last} onClick={() => setPage(page + 1)}><Icon name="next" /></button>
    </div>
  );
  return { table: { ...meet, dates: dates.slice(page * DAYS, (page + 1) * DAYS) }, nav, show };
}
