import { Button, Checkbox, Group, Paper, Select, Stack, TextInput } from "@mantine/core";
import type { RecruitQuestionInput, RecruitQuestionKind } from "@/lib/api";
import { EMPTY_QUESTION, EVENT_QUESTION_KINDS, isChoice, QUESTION_KINDS } from "@/lib/club";
import { OptionInputs } from "./OptionInputs";

const MAX_QUESTIONS = 10;

/** 질문을 만든다. event면 행사의 참석 신청서라 사진도 받는다 */
export function Questions({ questions, disabled, event = false, onChange }: { questions: RecruitQuestionInput[]; disabled: boolean; event?: boolean; onChange: (questions: RecruitQuestionInput[]) => void }) {
  return (
    <>
      {questions.map((it, i) => {
        const set = (next: Partial<RecruitQuestionInput>) => onChange(questions.map((old, at) => (at === i ? { ...old, ...next } : old)));
        return (
          <Paper key={i} withBorder p="md" component="fieldset" disabled={disabled}>
            <Stack>
              <TextInput label={`질문 ${i + 1}`} required maxLength={100} autoComplete="off" value={it.content} onChange={(e) => set({ content: e.target.value })} />
              <Select label="답하는 방법" allowDeselect={false} disabled={disabled} data={event ? EVENT_QUESTION_KINDS : QUESTION_KINDS} value={it.kind} onChange={(kind) => set({ kind: kind as RecruitQuestionKind })} />
              {isChoice(it.kind) ? <OptionInputs options={it.options} disabled={disabled} onChange={(options) => set({ options })} /> : null}
              <Checkbox label="꼭 답해야 해요" checked={it.required} onChange={(e) => set({ required: e.target.checked })} />
              {disabled ? null : <Group><Button variant="default" aria-label={`질문 ${i + 1} 지우기`} onClick={() => onChange(questions.filter((_, at) => at !== i))}>질문 지우기</Button></Group>}
            </Stack>
          </Paper>
        );
      })}
      {questions.length < MAX_QUESTIONS && !disabled ? <Group><Button variant="default" onClick={() => onChange([...questions, EMPTY_QUESTION])}>질문 넣기</Button></Group> : null}
    </>
  );
}
