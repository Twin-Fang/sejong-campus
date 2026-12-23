"use client";

import Link from "next/link";
import { useEffect, useMemo, useState, type ReactNode } from "react";
import { getCampusMap, type CampusBuilding, type CampusEvent } from "@/lib/api";
import { liveMap } from "@/lib/campus";
import { KnowledgeGraph } from "./KnowledgeGraph";
import { Logo } from "./Logo";
import { CampusMap } from "./map/CampusMap";
import { ThemeToggle } from "./ThemeToggle";
import { Wordmark } from "./Wordmark";
import s from "./AuthShell.module.css";

const SLIDES = ["캠퍼스 지도 보기", "지식 그래프 보기"];
const TURN_MS = 7000;

// 받침이 있으면 "이", 없으면 "가". 한글로 끝나지 않으면 "이(가)"로 적는다
function subject(word: string): string {
  const code = word.charCodeAt(word.length - 1) - 0xac00;
  return word + (code < 0 || code > 11171 ? "이(가)" : code % 28 ? "이" : "가");
}

/** 로그인·온보딩이 같이 쓰는 틀. 그림 두 장(3D 캠퍼스 지도, 지식 그래프)은 화면이 바뀌어도 그대로 남고 7초마다 서서히 바뀐다. */
export function AuthShell({ children }: { children: ReactNode }) {
  // 처음에는 그림만 전체로 보이고, 곧바로 폼 칸이 들어온다
  const [entered, setEntered] = useState(false);
  const [at, setAt] = useState(0);
  const [turns, setTurns] = useState(0); // 점을 누르면 7초를 처음부터 다시 센다
  const [campus, setCampus] = useState<{ buildings: CampusBuilding[]; now: CampusEvent[] } | null>(null);
  const [night, setNight] = useState(false);
  useEffect(() => {
    const id = requestAnimationFrame(() => setEntered(true));
    // 건물 정보를 받지 못하면(로그인 전이라 막혔을 때도) 배경 지도만 그린다
    getCampusMap().then((d) => setCampus({ buildings: d.buildings, now: d.events.now }), () => setCampus({ buildings: [], now: [] }));
    return () => cancelAnimationFrame(id);
  }, []);
  useEffect(() => {
    if (matchMedia("(prefers-reduced-motion: reduce)").matches) return;
    const id = setInterval(() => setAt((now) => 1 - now), TURN_MS);
    return () => clearInterval(id);
  }, [turns]);
  const live = useMemo(() => liveMap(campus?.now ?? []), [campus]);
  const first = campus?.now[0];

  return (
    <div className={entered ? `${s.auth} ${s.in}` : s.auth} data-at={at} data-night={night ? "" : undefined}>
      <header className={s.top}>
        <Link href="/" className={s.brand}><Logo /><Wordmark /></Link>
        <ThemeToggle />
      </header>
      <aside className={s.show}>
        <div className={s.layer} data-night={night ? "" : undefined} aria-hidden={at !== 0}>
          <div className={s.mapbox}><CampusMap buildings={campus?.buildings ?? null} live={live} onNight={setNight} /></div>
          <div className={s.say}>
            <h2>지금 캠퍼스에서 <br />열리는 일을 봐요</h2>
            <p>{first ? `${first.building.name}에서 ${subject(first.title)} 열리고 있어요.` : "건물마다 열리는 행사와 공지를 지도에서 봐요."}</p>
          </div>
          <small className={s.osm}>© OpenStreetMap contributors</small>
        </div>
        <div className={s.layer} aria-hidden={at !== 1}>
          <div className={s.graph}><KnowledgeGraph cap={90} /></div>
          <div className={s.say}>
            <h2>학교 소식, <br />물어보면 찾아 드려요</h2>
            <p>공지와 행사가 이어진 지식에서 근거와 함께 답해요.</p>
          </div>
        </div>
        <p className={s.dots}>
          {SLIDES.map((label, i) => (
            <button key={label} type="button" aria-label={label} aria-current={at === i ? "true" : undefined} onClick={() => { setAt(i); setTurns((n) => n + 1); }} />
          ))}
        </p>
      </aside>
      {children}
    </div>
  );
}

/** 틀 안의 폼 칸. screen에 따라 놓이는 자리가 달라진다. */
export function AuthPanel({ screen, children }: { screen: "login" | "step" | "done"; children: ReactNode }) {
  return <section className={s.panel} data-screen={screen}>{children}</section>;
}

export { s as authStyles };
