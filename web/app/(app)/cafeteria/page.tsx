"use client";

import Link from "next/link";
import { useEffect, useState } from "react";
import { Skeleton, THREE } from "@/components/Skeleton";
import { LoadFailed } from "@/components/state/AppStates";
import { ApiError, getCafeterias, type Cafeteria } from "@/lib/api";
import { cafeteriaPlace, price, upcomingMenus } from "@/lib/cafeteria";
import { localDate } from "@/lib/saves";
import a from "../account.module.css";
import s from "./cafeteria.module.css";

function Menus({ cafeteria, today }: { cafeteria: Cafeteria; today: string }) {
  const menus = upcomingMenus(cafeteria, today);
  if (menus.length === 0) return <p className={a.none}>메뉴는 가게에서 확인해 주세요.</p>;
  if (menus[0].date !== null) {
    return (
      <ul className={s.days}>
        {menus.map((m) => <li key={`${m.date}-${m.meal}`}><b>{Number(m.date!.slice(5, 7))}월 {Number(m.date!.slice(8))}일 {m.meal}</b><span>{m.name}</span><small>{price(m.price)}</small></li>)}
      </ul>
    );
  }
  return (
    <details className={s.all}>
      <summary>메뉴 {menus.length}개 보기</summary>
      <ul className={s.menus}>{menus.map((m, i) => <li key={i}><span>{m.name}</span><b>{price(m.price)}</b></li>)}</ul>
    </details>
  );
}

export default function CafeteriaPage() {
  const [rows, setRows] = useState<Cafeteria[] | null>(null);
  const [error, setError] = useState("");
  const [today] = useState(() => localDate());
  useEffect(() => {
    getCafeterias().then(setRows, (err) => setError(err instanceof ApiError ? err.message : "잠시 뒤 다시 시도해 주세요."));
  }, []);

  if (error) return <LoadFailed title="식당 정보를 불러오지 못했어요" desc={error} />;
  return (
    <div className={a.page}>
      <h1>교내 식당</h1>
      <p className={a.sub}>메뉴판 기준이에요. 영업시간은 학교 식당안내를 옮겼어요.</p>
      {rows === null ? (
        <div inert>{THREE.map((i) => <section key={i} className={a.sec}><h2><Skeleton w="6em" /></h2><p className={a.none}><Skeleton w="70%" /></p></section>)}</div>
      ) : rows.map((c) => (
        <section key={c.name} className={a.sec}>
          <h2 className={s.name}>{c.name}<Link href={`/map?building=${encodeURIComponent(c.building)}`}>지도에서 보기</Link></h2>
          <p className={s.where}>{cafeteriaPlace(c)}</p>
          <dl className={s.hours}>
            <div><dt>학기중</dt><dd>{c.semesterHours}</dd></div>
            <div><dt>방학중</dt><dd>{c.vacationHours}</dd></div>
          </dl>
          <Menus cafeteria={c} today={today} />
        </section>
      ))}
    </div>
  );
}
