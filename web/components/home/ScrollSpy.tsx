"use client";

import { useEffect, useState } from "react";
import s from "@/app/(app)/home.module.css";

const HIDE_MS = 1200;

/** 구역 표시(스크롤 스파이): 오른쪽 가장자리 눈금으로 지금 어느 구역인지와 남은 구역을 보인다. 스크롤하는 동안만 보이고, 멈추면 사라진다. 눈금에 올리면 이름이 나오고, 누르면 그 구역으로 간다. */
export function ScrollSpy({ sections, inverse }: { sections: { id: string; label: string }[]; /** 이 구역 위에서는 흰색으로 바꾼다(크림슨 띠) */ inverse: string }) {
  const [at, setAt] = useState(0);
  const [show, setShow] = useState(false);
  const ids = sections.map((x) => x.id).join(",");
  useEffect(() => {
    const list = ids.split(",");
    // 화면 가운데 띠에 걸친 구역이 지금 구역이다
    const seen = new IntersectionObserver((entries) => entries.forEach((e) => { if (e.isIntersecting) setAt(list.indexOf(e.target.id)); }), { rootMargin: "-45% 0px -45% 0px" });
    list.forEach((id) => { const el = document.getElementById(id); if (el) seen.observe(el); });
    let off = 0;
    const moved = () => { setShow(true); clearTimeout(off); off = window.setTimeout(() => setShow(false), HIDE_MS); };
    addEventListener("scroll", moved, { passive: true });
    return () => { seen.disconnect(); removeEventListener("scroll", moved); clearTimeout(off); };
  }, [ids]);
  const go = (id: string) => document.getElementById(id)?.scrollIntoView({ behavior: matchMedia("(prefers-reduced-motion: reduce)").matches ? "auto" : "smooth" });
  return (
    <>
      {/* 사라져 있을 때도 오른쪽 가장자리에 마우스를 대면 나오게 잡는 자리 */}
      <i className={s.edge} aria-hidden="true" />
      <nav className={s.spy} aria-label="홈 구역" data-show={show ? "" : undefined} data-inv={sections[at]?.id === inverse ? "" : undefined}>
        {sections.map((x, i) => (
          <a key={x.id} href={`#${x.id}`} aria-current={i === at ? "true" : undefined} data-done={i < at ? "" : undefined} onClick={(e) => { e.preventDefault(); go(x.id); }}><span>{x.label}</span></a>
        ))}
      </nav>
    </>
  );
}
