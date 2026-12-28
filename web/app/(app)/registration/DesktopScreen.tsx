import { useEffect, useRef, useState, type CSSProperties, type PointerEvent, type ReactNode } from "react";
import { scheduleText, type Subject } from "@/lib/registration";
import { useMe } from "@/lib/me";
import { Glyph } from "./Glyph";
import { Kinds } from "./Kinds";
import { creditText, creditsOf, MAX_CREDITS, sessionText, WARNING, type ScreenProps } from "./screen";
import s from "./practice.module.css";

/** 표의 열: 이름, 폭, 거르기 단추가 있는지 */
type Column = [name: string, width: number, filter?: boolean];
const TARGET_COLUMNS: Column[] = [["순번", 40], ["신청", 69], ["학수번호", 90, true], ["분반", 60, true], ["개설학과", 198, true], ["교과목명", 256, true], ["수업계획서", 89], ["강의언어", 80, true], ["학점/이론/실습", 104, true], ["이수", 60, true], ["학년", 60, true], ["시간표", 251, true], ["인원보기", 70], ["수강대상 및 유의사항", 290, true], ["사이버강좌", 106, true]];
const HISTORY_COLUMNS: Column[] = [["순번", 40], ["삭제", 69], ["학수번호", 90, true], ["분반", 60, true], ["개설학과", 194, true], ["교과목명", 267, true], ["수업계획서", 96], ["강의언어", 80, true], ["학점/이론/실습", 112, true], ["이수", 60, true], ["재수강", 70, true], ["시간표", 242, true], ["인원보기", 82], ["수강대상 및 유의사항", 260, true], ["사이버강좌", 87, true]];
/** 가로로 밀어도 남는 순번 열의 폭 */
const FIXED_WIDTH = 40;
const LOOK = ["교과과정조회", "동일과목조회", "강의시간표/수업계획서조회", "수강내역조회/출력"];
const MENU = ["교과과정조회", "동일과목조회", "강의시간표/수업계획서조회", "관심과목 담기", "수강신청", "수강내역조회/출력", "수강철회신청", "계절학기 개설희망신청", "계절학기 수강포기신청"];
const PATH = ["학부생학사정보", "수업/성적", "강좌조회 및 수강신청", "수강신청"];
const SETTING_RAYS = "M8.5 0v3M8.5 14v3M0 8.5h3M14 8.5h3M2.5 2.5l2 2M12.5 12.5l2 2M14.5 2.5l-2 2M4.5 12.5l-2 2";

const ratioOf = (rail: HTMLElement, scroller: HTMLElement) => rail.clientWidth / (scroller.scrollWidth - FIXED_WIDTH);

/** 순번 열을 뺀 만큼만 움직이는 가로 스크롤 막대가 있는 표 */
function Grid({ columns, className, label, isEmpty, children }: { columns: Column[]; className: string; label: string; isEmpty: boolean; children: ReactNode }) {
  const scroller = useRef<HTMLDivElement>(null), rail = useRef<HTMLDivElement>(null), dragged = useRef<{ x: number; left: number } | null>(null);
  const [thumb, setThumb] = useState({ width: 0, left: 0 });
  useEffect(() => {
    const table = scroller.current, bar = rail.current;
    if (!table || !bar) return;
    const draw = () => setThumb({ width: Math.min(1, ratioOf(bar, table)) * bar.clientWidth, left: table.scrollLeft * ratioOf(bar, table) });
    const observer = new ResizeObserver(draw);
    observer.observe(table);
    table.addEventListener("scroll", draw);
    return () => { observer.disconnect(); table.removeEventListener("scroll", draw); };
  }, []);
  function drag(e: PointerEvent) {
    if (dragged.current && scroller.current && rail.current) scroller.current.scrollLeft = dragged.current.left + (e.clientX - dragged.current.x) / ratioOf(rail.current, scroller.current);
  }
  function grab(e: PointerEvent) {
    e.currentTarget.setPointerCapture(e.pointerId);
    dragged.current = { x: e.clientX, left: scroller.current?.scrollLeft ?? 0 };
  }
  return (
    <div className={`${s.grid} ${className}`}>
      <div className={s.scroller} ref={scroller}>
        <table aria-label={label} style={{ width: columns.reduce((sum, [, width]) => sum + width, 0) }}>
          <thead><tr>{columns.map(([name, width, filter], i) => <th key={name} scope="col" style={{ width }} className={i ? undefined : s.fixed} data-filter={filter || undefined}><span>{name}</span></th>)}</tr></thead>
          <tbody>{children}</tbody>
        </table>
      </div>
      {isEmpty ? <p className={s.none}>조회된 내역이 없습니다.</p> : null}
      <div className={s.rail} ref={rail} aria-hidden="true"><i style={thumb} onPointerDown={grab} onPointerMove={drag} onPointerUp={() => { dragged.current = null; }} onPointerCancel={() => { dragged.current = null; }} /></div>
    </div>
  );
}

function Row({ subject, index, action, year, focused, onFocus, onAct, onSeats }: { subject: Subject; index: number; action: string; year: string; focused: boolean; onFocus: () => void; onAct: () => void; onSeats: () => void }) {
  const { lecture } = subject;
  return (
    <tr data-focused={focused || undefined} onClick={onFocus}>
      <td className={s.fixed}>{index + 1}</td>
      <td className={s.center}><button type="button" className={`${s.red} ${s.act1}`} onClick={onAct} aria-label={`${lecture.name} ${action}`}>{action}</button></td>
      <td className={s.center}>{lecture.courseNumber}</td>
      <td className={s.center}>{lecture.section}</td>
      <td>{lecture.department}</td>
      <td>{lecture.name}</td>
      <td className={s.center}><span className={`${s.navy} ${s.plan}`} aria-hidden="true">수업계획서</span></td>
      <td />
      <td className={s.center}>{creditText(lecture)}</td>
      <td className={s.center}>{lecture.category}</td>
      <td className={s.center}>{year}</td>
      <td>{scheduleText(lecture)}</td>
      <td className={s.center}><button type="button" className={`${s.navy} ${s.act3}`} onClick={onSeats} aria-label={`${lecture.name} 수강인원`}>수강인원</button></td>
      <td /><td />
    </tr>
  );
}

function Count({ count, off, className, children }: { count: number; off?: boolean; className: string; children?: ReactNode }) {
  return (
    <div className={`${s.count} ${className}`}>
      {children}
      <span aria-hidden="true" className={`${s.field} ${s.select}`} data-off={off || undefined}>건수</span><u /><span>총 <b>{count}</b> 건</span><u />
      <svg width="18" height="16" viewBox="0 0 18 16" fill="none" stroke="currentColor" aria-hidden="true"><rect x="4" y="4" width="10" height="8" strokeWidth="2" /><path d="M1 4V1h3M14 1h3v3M17 12v3h-3M4 15H1v-3" strokeWidth="1.3" /></svg>
    </div>
  );
}

/** 검색 조건 한 칸. end는 이름이 끝나는 자리, gap은 화면이 좁을 때 오른쪽에 비워 둘 폭이다 */
function Condition({ label, end, top, boxes, gap }: { label: string; end: number; top: number; boxes: { value: string; left: number; width: number; chosen?: boolean }[]; gap?: number }) {
  return (
    <>
      <span className={s.name} style={{ right: `calc(100% - ${end}px)`, top }}>{label}</span>
      {boxes.map(({ value, left, width, chosen }) => <div key={left} className={chosen ? `${s.field} ${s.select} ${s.required} ${s.gray}` : s.field} style={{ left, top, "--width": `${width}px`, "--left": `${left}px`, "--gap": gap && `${gap}px` } as CSSProperties}>{value}</div>)}
    </>
  );
}

function TopBar({ name, sessionLeft }: { name: string; sessionLeft: number }) {
  return (
    <header className={s.topbar}>
      <b className={s.logo}>수강신청 연습</b>
      <b className={s.system} aria-hidden="true">학부생학사정보</b><b className={s.service} aria-hidden="true">학생서비스</b>
      <div className={s.user}><b>{name}</b>님{sessionText(sessionLeft)}</div>
      <div className={s.tools} aria-hidden="true">
        <svg style={{ right: 361 }} className={s.arrows} width="26" height="14" viewBox="0 0 26 14" fill="none" stroke="currentColor" strokeWidth="1.6"><path d="M8 1.5v11L2 7zM18 1.5v11L24 7z" /></svg>
        <span style={{ right: 206 }}><Glyph name="out" size={15} /></span>
        <b style={{ right: 183 }}>PC</b><small style={{ right: 160 }}>▾</small><b style={{ right: 120 }}>KOR</b><small style={{ right: 101 }}>▾</small>
        <svg style={{ right: 73 }} width="16" height="17" viewBox="0 0 16 17" fill="currentColor"><path d="M8 0c1 0 1.4.7 1.4 1.5C12 2.2 13 4.5 13 7v4l2 2.5H1L3 11V7c0-2.5 1-4.8 3.6-5.5C6.6.7 7 0 8 0zM6 14.5h4a2 2 0 01-4 0z" /></svg>
        <svg style={{ right: 47 }} width="17" height="17" viewBox="0 0 17 17" fill="none" stroke="currentColor" strokeWidth="2"><circle cx="8.5" cy="8.5" r="5" /><circle cx="8.5" cy="8.5" r="1.7" fill="currentColor" stroke="none" /><path d={SETTING_RAYS} /></svg>
        <svg style={{ right: 22 }} width="16" height="16" fill="currentColor">{[0, 6, 12].flatMap((x) => [0, 6, 12].map((y) => <rect key={`${x}-${y}`} x={x} y={y} width="4" height="4" />))}</svg>
      </div>
    </header>
  );
}

/** 모양만 있는 옆 메뉴와 탭 줄 */
function Decoration() {
  return (
    <div aria-hidden="true">
      <div className={s.side}>
        <div className={s.sideHead}>학부생학사정보<Glyph name="star" size={16} /><Glyph name="search" size={14} stroke={2.4} /><Glyph name="back" size={14} /></div>
        <div className={s.group}>학적/졸업<Glyph name="down" size={14} stroke={1.3} /></div>
        <div className={s.group} data-on="">수업/성적<Glyph name="up" size={14} stroke={1.8} /></div>
        <div className={s.branch} data-on=""><Glyph name="minus" size={11} stroke={1.3} />강좌조회 및 수강신청</div>
        <ul>{MENU.map((it) => <li key={it} data-on={it === "수강신청" || undefined}>{LOOK.includes(it) ? <Glyph name="look" size={13} stroke={1.2} /> : <Glyph name="write" size={12} stroke={1.3} />}{it}</li>)}</ul>
        {["공결신청 및 채플출결조회", "성적 및 강의평가"].map((it) => <div key={it} className={s.branch}><Glyph name="plus" size={11} stroke={1.3} />{it}</div>)}
        {["장학/등록 및 학생지원", "포상/징계"].map((it) => <div key={it} className={s.group}>{it}<Glyph name="down" size={14} stroke={1.3} /></div>)}
      </div>
      <div className={s.tabs}><div className={s.tab}>수강신청<Glyph name="close" size={8} stroke={1.2} /></div><Glyph name="close" size={14} stroke={1.2} /><em><Glyph name="up" size={10} stroke={1.8} /></em></div>
    </div>
  );
}

/** PC에서 보는 수강신청 화면 */
export function DesktopScreen({ practice, year, termName }: ScreenProps) {
  const me = useMe(), { targets, history, focused, setFocused, searched } = practice;
  const second = (kind: "DOUBLE" | "MINOR") => (me.secondMajor?.kind === kind ? me.secondMajor.department : "");
  return (
    <div className={s.app}>
      <TopBar name={me.name} sessionLeft={practice.sessionLeft} />
      <Decoration />
      <div className={s.main}>
        <h1>수강신청</h1>
        <div className={s.path} aria-hidden="true"><Glyph name="home" size={15} stroke={1} />{PATH.map((it) => <span key={it}><Glyph name="right" size={9} stroke={1.8} />{it}</span>)}<u /><Glyph name="star" size={16} /></div>
        <section className={s.search} aria-label="검색 조건">
          <Condition label="조직분류" end={90} top={4} boxes={[{ value: "학부", left: 100, width: 291, chosen: true }]} />
          <Condition label="년도/학기" end={464} top={4} boxes={[{ value: `${year} / ${termName}`, left: 474, width: 291, chosen: true }]} />
          <Condition label="주전공(교직)" end={90} top={32} boxes={[{ value: me.major, left: 100, width: 233 }, { value: me.grade && `${me.grade}학년`, left: 337, width: 234 }]} />
          <Condition label="복수전공(교직)" end={671} top={32} boxes={[{ value: second("DOUBLE"), left: 681, width: 193 }]} />
          <Condition label="부전공(교직)" end={975} top={32} boxes={[{ value: second("MINOR"), left: 984, width: 194 }]} />
          <span className={s.name} aria-hidden="true" style={{ right: "calc(100% - 90px)", top: 60 }}>검색구분</span><Kinds className={s.kind} />
          <Condition label="관심과목:" end={368} top={60} boxes={[{ value: "학부", left: 377, width: 194, chosen: true }, { value: me.major, left: 575, width: 601 }]} gap={101} />
          <button type="button" className={s.go} onClick={practice.pressSearch}><Glyph name="search" size={14} stroke={2.4} />검색</button>
        </section>
        <h2 style={{ top: 159 }}><i className={s.bar} />수강대상교과목</h2>
        <Count className={s.targetCount} count={targets.length} />
        <Grid className={s.targets} label="수강대상교과목" columns={TARGET_COLUMNS} isEmpty={!targets.length}>
          {targets.map((it, i) => <Row key={it.lecture.key} subject={it} index={i} action="신청" year={it.lecture.gradeLevel} focused={it.lecture.key === focused.target} onFocus={() => setFocused({ ...focused, target: it.lecture.key })} onAct={() => practice.openCode(it)} onSeats={() => practice.openSeats(it)} />)}
        </Grid>
        <h2 style={{ top: 550 }}><i className={s.bar} />수강신청내역</h2>
        <button type="button" className={`${s.red} ${s.reload}`} disabled={!searched} onClick={practice.reload}>재조회</button>
        <p className={s.sums}>수강가능학점 : {MAX_CREDITS}{"  "}<span> 신청과목수 : {history.length}{"   "}신청학점 : {creditsOf(history)}</span></p>
        <Count className={s.historyCount} count={history.length} off={!searched}>
          <span aria-hidden="true" className={`${s.navy} ${s.paper}`} data-off={!searched || undefined}>수강신청확인부</span>
          <span aria-hidden="true" className={`${s.navy} ${s.paper}`} data-off={!searched || undefined}>강의시간표</span>
        </Count>
        <Grid className={`${s.history} ${searched ? "" : s.before}`} label="수강신청내역" columns={HISTORY_COLUMNS} isEmpty={!history.length}>
          {history.map((it, i) => <Row key={it.lecture.key} subject={it} index={i} action="삭제" year="" focused={it.lecture.key === focused.history} onFocus={() => setFocused({ ...focused, history: it.lecture.key })} onAct={() => practice.openDrop(it)} onSeats={() => practice.openSeats(it)} />)}
        </Grid>
        <div className={s.foot} />
        <p className={s.warning}>{WARNING}</p>
      </div>
    </div>
  );
}
