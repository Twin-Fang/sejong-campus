import { Fragment } from "react";
import { scheduleText, type Subject } from "@/lib/registration";
import { useMe } from "@/lib/me";
import { Glyph } from "./Glyph";
import { Kinds } from "./Kinds";
import { creditText, creditsOf, MAX_CREDITS, sessionText, WARNING, type ScreenProps } from "./screen";
import s from "./practice.module.css";

function Rows({ subjects, focused, action, onFocus, onSeats, onAct }: { subjects: Subject[]; focused?: string; action: string; onFocus: (key: string) => void; onSeats: (subject: Subject) => void; onAct: (subject: Subject) => void }) {
  if (!subjects.length) return <div className={s.cards}><p className={s.none}>조회된 내역이 없습니다.</p></div>;
  return (
    <ol className={s.cards}>
      {subjects.map((it, i) => {
        const { lecture } = it, lines = [[`${lecture.courseNumber}-${lecture.section}`, lecture.category, creditText(lecture)].filter(Boolean).join(" · "), scheduleText(lecture)];
        return (
          <li key={lecture.key} data-focused={lecture.key === focused || undefined} onClick={() => onFocus(lecture.key)}>
            <span className={s.number} aria-hidden="true">{i + 1}</span>
            <div className={s.about}><b>{lecture.name}</b>{lines.filter(Boolean).map((line, n) => <Fragment key={line}>{n ? <br /> : null}<span>{line}</span></Fragment>)}</div>
            <div className={s.buttons}>
              <button type="button" className={s.navy} onClick={() => onSeats(it)} aria-label={`${lecture.name} 수강인원`}>수강인원</button>
              <button type="button" className={s.red} onClick={() => onAct(it)} aria-label={`${lecture.name} ${action}`}>{action}</button>
            </div>
          </li>
        );
      })}
    </ol>
  );
}

/** 휴대폰에서 보는 수강신청 화면 */
export function MobileScreen({ practice, year, termName }: ScreenProps) {
  const me = useMe(), { targets, history, focused, setFocused } = practice;
  return (
    <div className={s.phone}>
      <header className={s.phoneTop}><b>수강신청 연습</b><span><b>{me.name}</b>님{sessionText(practice.sessionLeft)}</span></header>
      <div className={s.phoneMenu} aria-hidden="true">학부생학사정보<span><Glyph name="star" size={16} /><Glyph name="search" size={14} stroke={2.4} /></span></div>
      <div className={s.phoneMain}>
        <h1>수강신청</h1>
        <section className={s.phoneSearch} aria-label="검색 조건">
          <span>년도/학기</span><div className={`${s.field} ${s.select} ${s.required} ${s.gray}`}>{year} / {termName}</div>
          <span aria-hidden="true">검색구분</span><Kinds /><button type="button" className={s.go} onClick={practice.pressSearch}><Glyph name="search" size={14} stroke={2.4} />검색</button>
        </section>
        <div className={s.phoneHead}><h2><i className={s.bar} />수강대상교과목</h2><span>총 <b>{targets.length}</b> 건</span></div>
        <Rows subjects={targets} focused={focused.target} action="신청" onFocus={(target) => setFocused({ ...focused, target })} onSeats={practice.openSeats} onAct={(it) => practice.openCode(it)} />
        <div className={s.phoneHead}><h2><i className={s.bar} />수강신청내역</h2><span>총 <b>{history.length}</b> 건</span></div>
        <div className={`${s.phoneHead} ${s.phoneSums}`}>
          <p>수강가능학점 : {MAX_CREDITS} <span>신청과목수 : {history.length}</span><span>신청학점 : {creditsOf(history)}</span></p>
          <button type="button" className={s.red} disabled={!practice.searched} onClick={practice.reload}>재조회</button>
        </div>
        <Rows subjects={history} focused={focused.history} action="삭제" onFocus={(key) => setFocused({ ...focused, history: key })} onSeats={practice.openSeats} onAct={practice.openDrop} />
        <p className={s.phoneWarning}>{WARNING}</p>
      </div>
    </div>
  );
}
