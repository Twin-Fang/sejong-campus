import { Button, Checkbox, Group, Paper, Select, Stack, Textarea, TextInput } from "@mantine/core";
import { useCallback, useState } from "react";
import { adminClubApi, type ClubApplyType, type ClubPost, type ClubPostType, type RecruitQuestionInput, type RecruitQuestionKind } from "@/lib/api";
import { APPLY_TYPES, checkPost, EMPTY_QUESTION, isChoice, postFields, QUESTION_KINDS, toPostInput } from "@/lib/club";
import { useLoad } from "../../useLoad";
import { useAct } from "../useAct";
import { OptionInputs } from "./OptionInputs";
import { Form, Waiting } from "./parts";

const MAX_QUESTIONS = 10;
type Props = { clubId: string; type: ClubPostType; old?: ClubPost; onDone: () => void; onClose: () => void };

function Questions({ questions, disabled, onChange }: { questions: RecruitQuestionInput[]; disabled: boolean; onChange: (questions: RecruitQuestionInput[]) => void }) {
  return (
    <>
      {questions.map((it, i) => {
        const set = (next: Partial<RecruitQuestionInput>) => onChange(questions.map((old, at) => (at === i ? { ...old, ...next } : old)));
        return (
          <Paper key={i} withBorder p="md" component="fieldset" disabled={disabled}>
            <Stack>
              <TextInput label={`질문 ${i + 1}`} required maxLength={100} autoComplete="off" value={it.content} onChange={(e) => set({ content: e.target.value })} />
              <Select label="답하는 방법" allowDeselect={false} disabled={disabled} data={QUESTION_KINDS} value={it.kind} onChange={(kind) => set({ kind: kind as RecruitQuestionKind })} />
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

/** locked면 이미 지원한 학생이 있어 지원 방법과 질문을 바꿀 수 없다. 관리자는 새 포스터를 붙일 수 없고 빼기만 한다 */
function Fields({ clubId, type, old, locked = false, onDone, onClose }: Props & { locked?: boolean }) {
  const [input, setInput] = useState(() => postFields(type, old)), { busy, act } = useAct(), { badUrl, badDates, ready } = checkPost(type, input), recruit = type === "RECRUIT", byLink = recruit && input.applyType === "LINK";
  const set = (next: Partial<typeof input>) => setInput({ ...input, ...next });
  const save = () => act(() => adminClubApi.savePost(clubId, old?.id ?? null, toPostInput(type, input)), old ? "글을 고쳤어요" : "글을 올렸어요").then((ok) => { if (ok) onDone(); });
  return (
    <Form title={`${recruit ? "모집 글" : "소식"} ${old ? "고치기" : "쓰기"}`} about="동아리 이름으로 올라가고 누구나 볼 수 있어요." submit={old ? "고친 글 저장하기" : recruit ? "모집 글 올리기" : "소식 올리기"} busy={busy} ready={ready} onSubmit={() => void save()} onClose={onClose}>
      <TextInput label="제목" required maxLength={60} value={input.title} onChange={(e) => set({ title: e.target.value })} />
      <TextInput label={recruit ? "시작하는 날" : "열리는 날"} description={recruit ? undefined : "없으면 비워 두세요"} required={recruit} type="date" value={input.startsOn} onChange={(e) => set({ startsOn: e.target.value })} />
      {input.always ? null : <TextInput label="끝나는 날" description={recruit ? undefined : "없으면 비워 두세요"} required={recruit} type="date" min={input.startsOn} error={badDates ? "끝나는 날은 시작하는 날과 같거나 뒤여야 해요." : null} value={input.endsOn} onChange={(e) => set({ endsOn: e.target.value })} />}
      {recruit ? (
        <>
          <Checkbox label="언제든 지원할 수 있어요" checked={input.always} onChange={(e) => set({ always: e.target.checked })} />
          <TextInput label="대상" description="없으면 비워 두세요" maxLength={100} value={input.target} onChange={(e) => set({ target: e.target.value })} />
          <Select label="지원을 어떻게 받을까요?" description={locked ? "이미 지원한 학생이 있어서 지원 방법과 질문은 바꿀 수 없어요" : APPLY_TYPES.find((it) => it.value === input.applyType)!.about} allowDeselect={false} disabled={locked} data={APPLY_TYPES.map(({ value, label }) => ({ value, label }))} value={input.applyType} onChange={(next) => set({ applyType: next as ClubApplyType })} />
          {input.applyType === "IN_APP" ? <Questions questions={input.questions} disabled={locked} onChange={(questions) => set({ questions })} />
            : <Textarea label="지원 방법" description={byLink ? "없으면 비워 두세요" : undefined} required={!byLink} maxLength={300} autosize minRows={2} value={input.applyMethod} onChange={(e) => set({ applyMethod: e.target.value })} />}
        </>
      ) : null}
      {!recruit || byLink ? <TextInput label={recruit ? "지원 링크" : "링크"} description={recruit ? undefined : "없으면 비워 두세요"} required={byLink} type="url" placeholder="https://" maxLength={500} error={badUrl ? "https://로 시작하는 주소를 적어 주세요." : null} value={input.linkUrl} onChange={(e) => set({ linkUrl: e.target.value })} /> : null}
      <Textarea label="내용" description={recruit ? "없으면 비워 두세요" : undefined} required={!recruit} maxLength={3000} autosize minRows={6} value={input.content} onChange={(e) => set({ content: e.target.value })} />
      {input.image ? <Group><a href={input.image.url} target="_blank" rel="noopener noreferrer">포스터 보기</a><Button variant="default" onClick={() => set({ image: null })}>포스터 빼기</Button></Group> : null}
    </Form>
  );
}

/** 세종캠퍼스로 받는 글을 고칠 때는 이미 지원한 학생이 있는지 먼저 본다 */
function EditInApp({ old, ...props }: Props & { old: ClubPost }) {
  const { data, error } = useLoad(useCallback(() => adminClubApi.getApplications(props.clubId, old.id), [props.clubId, old.id]));
  return data ? <Fields {...props} old={old} locked={data.summary.total > 0} /> : <Waiting error={error} onBack={props.onClose} />;
}

/** 모집 글과 소식 쓰기. old를 주면 고친다 */
export const PostForm = ({ old, ...props }: Props) => (old?.applyType === "IN_APP" ? <EditInApp {...props} old={old} /> : <Fields {...props} old={old} />);
