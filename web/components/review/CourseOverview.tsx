"use client";

import { useEffect, useRef, useState } from "react";
import { Button } from "@/components/Button";
import { getCourseOverview } from "@/lib/api";
import s from "./review.module.css";

/** 학교 교과과정에 적힌 과목 개요. 없거나 받지 못하면 아무것도 그리지 않는다. */
export function CourseOverview({ courseNumber }: { courseNumber: string }) {
  const [overview, setOverview] = useState<string | null>(null);
  const [open, setOpen] = useState(false);
  const [long, setLong] = useState(false);
  const text = useRef<HTMLParagraphElement>(null);
  useEffect(() => {
    let alive = true;
    // 개요는 곁들이는 정보라 받지 못해도 알리지 않는다
    getCourseOverview(courseNumber).then((found) => { if (alive) setOverview(found.overview); }, () => { if (alive) setOverview(null); });
    return () => { alive = false; };
  }, [courseNumber]);
  // 넘치는지는 화면 너비와 글자 크기에 따라 달라서 그린 뒤에 잰다
  useEffect(() => {
    const p = text.current;
    if (!p || open) return;
    const observer = new ResizeObserver(() => setLong(p.scrollHeight > p.clientHeight));
    observer.observe(p);
    return () => observer.disconnect();
  }, [overview, open]);

  if (!overview) return null;
  return (
    <section className={s.overview}>
      <h2>과목 개요</h2>
      <p ref={text} data-clamped={open ? undefined : ""}>{overview}</p>
      {long ? <Button variant="link" aria-expanded={open} onClick={() => setOpen(!open)}>{open ? "개요 접기" : "개요 더 보기"}</Button> : null}
    </section>
  );
}
