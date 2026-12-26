import { Button } from "@/components/Button";
import { TextField } from "@/components/TextField";
import ui from "@/components/ui.module.css";
import type { RecruitQuestionInput, RecruitQuestionKind } from "@/lib/api";
import { isChoice, QUESTION_KINDS } from "@/lib/club";
import s from "./clubs.module.css";
import { areOptionsReady, Options } from "./Options";

const MAX = 10, EMPTY: RecruitQuestionInput = { content: "", kind: "SHORT_TEXT", options: ["", ""], required: true };

export const areQuestionsReady = (questions: RecruitQuestionInput[]) => questions.every((it) => it.content.trim() && (!isChoice(it.kind) || areOptionsReady(it.options)));

/** 지원서의 질문을 만든다. 보기는 고르는 질문이 아니어도 화면에 남겨 두었다가 보낼 때 뺀다 */
export function Questions({ questions, disabled, onChange }: { questions: RecruitQuestionInput[]; disabled: boolean; onChange: (questions: RecruitQuestionInput[]) => void }) {
  return (
    <>
      {questions.map((it, i) => {
        const set = (next: Partial<RecruitQuestionInput>) => onChange(questions.map((old, at) => (at === i ? { ...old, ...next } : old)));
        return (
          <fieldset key={i} className={s.question} disabled={disabled}>
            <legend>질문 {i + 1}</legend>
            <TextField label="무엇을 물어볼까요?" placeholder="우리 동아리에 지원한 이유가 뭐예요?" maxLength={100} autoComplete="off" value={it.content} onChange={(e) => set({ content: e.target.value })} />
            <label className={ui.field}>답하는 방법<select value={it.kind} onChange={(e) => set({ kind: e.target.value as RecruitQuestionKind })}>{QUESTION_KINDS.map((kind) => <option key={kind.value} value={kind.value}>{kind.label}</option>)}</select></label>
            {isChoice(it.kind) ? <Options options={it.options} disabled={disabled} onChange={(options) => set({ options })} /> : null}
            <label className={s.check} style={{ marginTop: 8 }}><input type="checkbox" checked={it.required} onChange={(e) => set({ required: e.target.checked })} />꼭 답해야 해요</label>
            {disabled ? null : <Button aria-label={`질문 ${i + 1} 지우기`} onClick={() => onChange(questions.filter((_, at) => at !== i))}>질문 지우기</Button>}
          </fieldset>
        );
      })}
      {questions.length < MAX && !disabled ? <div className={s.acts}><Button onClick={() => onChange([...questions, EMPTY])}>질문 넣기</Button></div> : null}
    </>
  );
}
