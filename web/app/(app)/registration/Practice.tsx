"use client";

import { useMediaQuery } from "@mantine/hooks";
import { useLayoutEffect, useRef, useState } from "react";
import { clockText, type Result, type Subject } from "@/lib/registration";
import { DesktopScreen } from "./DesktopScreen";
import { Glyph } from "./Glyph";
import { MobileScreen } from "./MobileScreen";
import { usePractice } from "./usePractice";
import { Windows } from "./Windows";
import s from "./practice.module.css";

const TOP_BUTTON_FROM = 200;

/** 연습 한 판. 학사정보시스템과 같은 화면이 우리 메뉴까지 모두 덮는다. 1024px부터 PC 화면, 그보다 좁으면 휴대폰 화면이다. */
export function Practice({ subjects, year, termName, onFinish, onStop }: { subjects: Subject[]; year: number; termName: string; onFinish: (result: Result) => void; onStop: () => void }) {
  const practice = usePractice(subjects, onFinish);
  const wide = useMediaQuery("(min-width: 1024px)", false, { getInitialValueInEffect: false });
  const [scrolled, setScrolled] = useState(false);
  const screen = useRef<HTMLDialogElement>(null);
  useLayoutEffect(() => {
    const el = screen.current;
    if (!el) return;
    // 덮인 머리줄과 아래 탭에 초점이 가지 않게 모달로 띄운다
    el.showModal();
    el.focus();
    return () => el.close();
  }, []);
  const Screen = wide ? DesktopScreen : MobileScreen;
  return (
    <dialog ref={screen} className={s.screen} aria-label="수강신청 연습" tabIndex={-1} closedby="none" onCancel={(e) => { if (e.target === e.currentTarget) e.preventDefault(); }} onScroll={(e) => { if (e.target === e.currentTarget) setScrolled(e.currentTarget.scrollTop >= TOP_BUTTON_FROM); }}>
      <div className={s.strip}>
        <span>학교에는 신청되지 않아요</span>
        <b role="timer">{clockText(practice.now)}</b>
        <span className={s.act}>
          {practice.isFinished ? <button type="button" onClick={practice.showResult}>결과 보기</button> : null}
          <button type="button" onClick={onStop}>그만하기</button>
        </span>
      </div>
      <Screen practice={practice} year={year} termName={termName} />
      {wide || scrolled ? <button type="button" className={s.fab} aria-label="맨 위로" onClick={() => screen.current?.scrollTo(0, 0)}><Glyph name="top" size={16} stroke={1.4} /></button> : null}
      <Windows practice={practice} year={year} termName={termName} />
    </dialog>
  );
}
