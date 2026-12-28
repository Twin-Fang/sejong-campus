import { useEffect, useLayoutEffect, useRef, useState, type CSSProperties, type ReactNode } from "react";
import type { Outcome, Subject } from "@/lib/registration";
import { Glyph } from "./Glyph";
import type { ScreenProps } from "./screen";
import type { Queue } from "./usePractice";
import s from "./practice.module.css";

const MESSAGE: Record<Outcome, string> = {
  SUCCESS: "과목이 신청 되었습니다. 수강신청내역을 재 조회 하시겠습니까?\n\n※ 취소를 선택하실 경우 [수강신청내역]이 갱신되지 않습니다.\n\n취소를 선택하실 경우 수강신청 최종 완료 후 반드시 [수강신청내역] 재 조회를 눌러 신청내역을 확인하세요. [수강신청내역]에 조회된 과목만이 정상적으로 수강신청된 과목입니다.",
  FULL: "수강여석이 없습니다!",
  WRONG_CODE: "입력하신 코드가 일치하지 않습니다.",
  ALREADY: "이미 수강신청된 과목입니다!",
};
const ask = (question: string, { lecture }: Subject) => `${question}\n\n교과목명(Course Title) : ${lecture.name}`;
/** 뒤에 선 사람은 기다리는 동안 이만큼까지 는다 */
const BEHIND = 2400;
const comma = (value: number) => value.toLocaleString("ko-KR");

/** 띄우는 동안만 그리는 모달. data-autofocus가 있는 것에 먼저 초점이 가고, 닫히면 누르던 곳으로 돌아간다 */
function Modal({ className, onClose, children, ...rest }: { className: string; onClose?: () => void; children: ReactNode; role?: "alertdialog"; "aria-label"?: string; "aria-describedby"?: string; "data-size"?: string }) {
  const ref = useRef<HTMLDialogElement>(null);
  useLayoutEffect(() => {
    const el = ref.current;
    if (!el) return;
    el.showModal();
    el.querySelector<HTMLElement>("[data-autofocus]")?.focus({ preventScroll: true });
    return () => el.close();
  }, []);
  return <dialog ref={ref} className={className} closedby={onClose ? "closerequest" : "none"} onCancel={(e) => { e.preventDefault(); e.stopPropagation(); onClose?.(); }} {...rest}>{children}</dialog>;
}

function Window({ title, onClose, children, actions, ...rest }: { title?: string; onClose: () => void; children: ReactNode; actions: ReactNode; className?: string; role?: "alertdialog"; "aria-label": string; "aria-describedby"?: string; "data-size"?: string }) {
  return (
    <Modal {...rest} className={`${s.window} ${rest.className ?? ""}`} onClose={onClose}>
      <div className={s.windowHead}>{title ? <h2>{title}</h2> : null}<button type="button" onClick={onClose} aria-label="닫기"><Glyph name="close" size={17} stroke={1.4} /></button></div>
      {children}
      <div className={s.windowFoot}>{actions}</div>
    </Modal>
  );
}

/** 묻거나 알리는 창. onNo가 없으면 확인만 있다 */
function Message({ size, text, onYes, onNo }: { size: "confirm" | "done" | "alert"; text: string; onYes: () => void; onNo?: () => void }) {
  return (
    <Window role="alertdialog" aria-label={onNo ? "확인" : "알림"} aria-describedby="registration-message" data-size={size} onClose={onNo ?? onYes} actions={<>
      {onNo ? <button type="button" onClick={onNo}>취소</button> : null}
      <button type="button" className={s.red} data-autofocus="" onClick={onYes}>확인</button>
    </>}>
      <div className={s.mark} aria-hidden="true">
        {size === "alert"
          ? <svg width="8" height="22" viewBox="0 0 8 22" fill="currentColor"><path d="M2 0h4l-.7 14H2.7z" /><circle cx="4" cy="19.5" r="2" /></svg>
          : <svg width="20" height="20" viewBox="0 0 20 20" fill="none" stroke="currentColor" strokeWidth="2"><path d="M2 10l6 6L18 4" /></svg>}
      </div>
      <p className={s.message} id="registration-message">{text}</p>
    </Window>
  );
}

function CodeWindow({ code, onRenew, onSubmit, onClose }: { code: string | null; onRenew: () => void; onSubmit: (typed: string) => void; onClose: () => void }) {
  const [typed, setTyped] = useState("");
  const input = useRef<HTMLInputElement>(null);
  useEffect(() => { if (code) input.current?.focus({ preventScroll: true }); }, [code]);
  return (
    <Window className={s.codeWindow} title="매크로방지 코드입력 (Anti-macro code input)" aria-label="매크로방지 코드입력" onClose={onClose} actions={<>
      <button type="button" onClick={() => (typed ? onSubmit(typed) : input.current?.focus())}>코드입력</button>
      <button type="button" onClick={onClose}>닫기</button>
    </>}>
      <span className={`${s.label} ${s.made}`}><i className={s.bar} />생성된 코드</span>
      <button type="button" className={`${s.red} ${s.renew}`} onClick={() => { setTyped(""); onRenew(); }}>재생성</button>
      <output className={s.code} aria-label="생성된 코드">{code}</output>
      <label className={`${s.label} ${s.typing}`} htmlFor="registration-code"><i className={s.bar} />생성된 코드 입력</label>
      <div className={`${s.input} ${s.required}`}><input ref={input} id="registration-code" data-autofocus="" inputMode="numeric" autoComplete="off" maxLength={4} value={typed} onChange={(e) => setTyped(e.target.value.replace(/\D/g, ""))} /></div>
      <p className={s.codeNote}>※ 코드가 표시되지 않는 경우 잠시 기다리거나 매크로방지 코드 입력 창을 닫고 새로 열어주세요.</p>
    </Window>
  );
}

function QueueWindow({ queue, now, onStop }: { queue: Queue; now: number; onStop: () => void }) {
  const passed = Math.min(1, Math.max(0, (now - queue.at) / queue.seconds));
  return (
    <Modal className={s.queue} aria-label="서비스 접속대기" onClose={onStop}>
      <h2>서비스 <span>접속대기 중</span>입니다.</h2>
      <p className={s.wait}>예상대기시간 : <em>{String(Math.max(1, Math.ceil(queue.seconds * (1 - passed)))).padStart(2, "0")}</em><small>초</small></p>
      <p className={s.progress}><i style={{ width: `${passed * 100}%` }} /></p>
      <p className={s.people}>고객님 앞에 <b className={s.ahead}>{comma(Math.round(queue.ahead * (1 - passed)))}</b><b className={s.unit}>명</b>&nbsp; , 뒤에 <b>{comma(1 + Math.round(passed * BEHIND))}명</b> 의 대기자가 있습니다.</p>
      <p className={s.guide}>현재 접속 사용자가 많아 대기 중이며, 잠시만 기다리시면<br />서비스로 자동 접속 됩니다.</p>
      <button type="button" className={s.stop} data-autofocus="" onClick={onStop}><span aria-hidden="true">×</span> 중지</button>
      <p className={s.again}>재 접속하시면 대기시간이 더 길어집니다.</p>
    </Modal>
  );
}

/** PC에서는 end(이름의 오른쪽 끝), left, top, width 자리에 놓고, 휴대폰에서는 span만큼 칸을 차지한다 */
type Place = { end: number; left: number; top: number; width: number; span?: number };
function Info({ label, value, place, unit, className = "" }: { label: string; value?: string | number; place: Place; unit?: number; className?: string }) {
  const style = { "--end": `${place.end}px`, "--left": `${place.left}px`, "--top": `${place.top}px`, "--width": `${place.width}px`, "--span": place.span ?? 1 } as CSSProperties;
  return <div className={className} style={style}><dt>{label}</dt><dd>{value}</dd>{unit ? <span aria-hidden="true" style={{ right: unit }}>명</span> : null}</div>;
}

function SeatsWindow({ subject: { lecture }, seats, year, termName, onClose }: { subject: Subject; seats: { total: number; left: number } | null; year: number; termName: string; onClose: () => void }) {
  const loaded = (value: string | number) => (seats ? value : "");
  return (
    <Window className={s.seatsWindow} title="수강인원" aria-label="수강인원" onClose={onClose} actions={<button type="button" data-autofocus="" onClick={onClose}>닫기</button>}>
      <dl className={s.info}>
        <Info label="조직분류" value={loaded("학부")} place={{ end: 528, left: 120, top: 5, width: 108 }} />
        <Info label="년도" value={loaded(year)} place={{ end: 332, left: 316, top: 5, width: 93 }} className={s.year} />
        <Info label="학기" value={loaded(termName)} place={{ end: 136, left: 512, top: 5, width: 98 }} />
        <Info label="개설학과전공" value={loaded(lecture.department)} place={{ end: 528, left: 120, top: 33, width: 304, span: 2 }} />
        <Info label="학년(학기)" value={loaded(lecture.gradeLevel)} place={{ end: 136, left: 512, top: 33, width: 98 }} />
        <Info label="교과목번호-분반" value={loaded(`${lecture.courseNumber}-${lecture.section}`)} place={{ end: 528, left: 120, top: 61, width: 108 }} />
        <Info label="교과목명" value={loaded(lecture.name)} place={{ end: 0, left: 231, top: 61, width: 379, span: 2 }} className={s.unlabeled} />
      </dl>
      <Glyph name="calendar" size={17} stroke={1} className={s.calendar} />
      <dl className={`${s.info} ${s.seats}`}>
        <Info label="총 수강인원" value={seats?.total} place={{ end: 529, left: 119, top: 4, width: 101 }} unit={329} />
        <Info label="남은 자리" value={seats?.left} place={{ end: 230, left: 419, top: 4, width: 101 }} unit={29} className={s.left} />
      </dl>
    </Window>
  );
}

/** 연습 중에 뜨는 모든 창. 처리중 막대는 뒤에 그려 열려 있는 창보다 위에 뜬다 */
export function Windows({ practice, year, termName }: ScreenProps) {
  const { opened, close } = practice;
  const isDone = opened?.kind === "judged" && opened.outcome === "SUCCESS";
  return (
    <>
      {opened?.kind === "early" ? <Message key="early" size="alert" text="서비스 기간이 아닙니다." onYes={close} /> : null}
      {opened?.kind === "queue" ? <QueueWindow queue={opened.queue} now={practice.now} onStop={practice.stopQueue} /> : null}
      {opened?.kind === "code" ? <CodeWindow code={opened.code} onRenew={() => practice.openCode(opened.subject, opened.startedAt)} onSubmit={practice.submitCode} onClose={close} /> : null}
      {opened?.kind === "confirm" ? <Message key="confirm" size="confirm" text={ask("선택한 과목을 수강신청 하시겠습니까?", opened.subject)} onYes={practice.confirmApply} onNo={close} /> : null}
      {opened?.kind === "judged" ? <Message key="judged" size={isDone ? "done" : "alert"} text={MESSAGE[opened.outcome]} onYes={isDone ? practice.reload : close} onNo={isDone ? close : undefined} /> : null}
      {opened?.kind === "drop" ? <Message key="drop" size="confirm" text={ask("선택한 과목을 삭제 하시겠습니까?", opened.subject)} onYes={practice.confirmDrop} onNo={close} /> : null}
      {opened?.kind === "seats" ? <SeatsWindow subject={opened.subject} seats={opened.seats} year={year} termName={termName} onClose={close} /> : null}
      {practice.busy ? <Modal className={s.busy} aria-label="데이터 처리중"><p role="status">데이터 처리중 입니다.</p><i /></Modal> : null}
    </>
  );
}
