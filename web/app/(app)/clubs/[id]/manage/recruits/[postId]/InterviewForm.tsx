import { useState } from "react";
import { Button } from "@/components/Button";
import m from "@/components/market/market.module.css";
import { TextField } from "@/components/TextField";
import type { RecruitInterview, RecruitInterviewInput } from "@/lib/api";
import { addWindow, checkInterview, interviewFields, toInterviewInput } from "@/lib/interview";
import { useKept } from "@/lib/kept";
import s from "../../../../clubs.module.css";
import r from "../../../../recruit.module.css";

/** 면접 시간을 열거나 고친다. fixed면 이미 시간을 알린 학생이 있어 장소와 답변 마감만 바꾼다 */
export function InterviewForm({ old, count, fixed, busy, onSave, onClose }: { old: RecruitInterview | null; count: number; fixed: boolean; busy: boolean; onSave: (input: RecruitInterviewInput) => void; onClose?: () => void }) {
  const [first] = useState(() => interviewFields(old)), [input, setInput] = useKept("interview", first), { problem, count: opened, seats, ready } = checkInterview(input);
  const set = (next: Partial<typeof first>) => setInput({ ...input, ...next });
  const setWindow = (index: number, next: Partial<(typeof first)["windows"][number]>) => set({ windows: input.windows.map((it, i) => (i === index ? { ...it, ...next } : it)) });
  return (
    <form className={`${s.section} ${s.write}`} onSubmit={(e) => { e.preventDefault(); if (ready) onSave(toInterviewInput(input)); }}>
      <h2>{old ? "면접 시간 고치기" : "면접 시간을 열어 주세요"}</h2>
      {fixed ? <p className={m.tip} style={{ marginTop: 12 }}>이미 시간을 알린 학생이 있어서 장소와 답변 마감만 바꿀 수 있어요.</p> : (
        <>
          <div className={r.windows}>
            {input.windows.map((it, i) => (
              <div key={i}>
                <div className={r.window}>
                  <TextField label="면접하는 날" type="date" value={it.day} onChange={(e) => setWindow(i, { day: e.target.value })} />
                  <TextField label="시작" type="time" value={it.startsTime} onChange={(e) => setWindow(i, { startsTime: e.target.value })} />
                  <TextField label="끝" type="time" value={it.endsTime} onChange={(e) => setWindow(i, { endsTime: e.target.value })} />
                </div>
                {input.windows.length > 1 ? <Button variant="link" aria-label={`${i + 1}번째 날 빼기`} onClick={() => set({ windows: input.windows.filter((_, index) => index !== i) })}>이 날 빼기</Button> : null}
              </div>
            ))}
          </div>
          {input.windows.length < 14 ? <div className={s.acts}><Button onClick={() => set({ windows: addWindow(input.windows) })}>날짜 더하기</Button></div> : null}
          <div className={s.dates}>
            <TextField label="한 번에 걸리는 시간(분)" type="number" inputMode="numeric" min={5} max={180} value={input.minutes} onChange={(e) => set({ minutes: e.target.value })} />
            <TextField label="같은 시간에 보는 인원" type="number" inputMode="numeric" min={1} max={20} value={input.capacity} onChange={(e) => set({ capacity: e.target.value })} />
          </div>
        </>
      )}
      <div className={m.form}>
        <TextField label="장소나 온라인 회의 링크" maxLength={300} placeholder="학생회관 동아리방" value={input.place} onChange={(e) => set({ place: e.target.value })} />
        <TextField label="언제까지 답을 받을까요?" type="datetime-local" value={input.until} onChange={(e) => set({ until: e.target.value })} />
      </div>
      {problem ? <p className={m.error} role="alert">{problem}</p> : opened && !fixed ? <p className={s.note} role="status">{opened}번 열고 {seats}명까지 볼 수 있어요.{seats < count ? ` 면접할 학생은 ${count}명이에요. 시간을 더 열어 주세요.` : ""}</p> : null}
      <div className={s.pair}>
        {onClose ? <Button onClick={onClose}>닫기</Button> : null}
        <Button type="submit" variant="danger" disabled={!ready || busy}>{old ? "고친 시간 저장하기" : count ? `${count}명에게 되는 시간 물어보기` : "면접 시간 열기"}</Button>
      </div>
    </form>
  );
}
