import { Button, Group, TextInput } from "@mantine/core";

const MIN = 2, MAX = 10;

/** 투표와 지원서의 고르는 질문이 함께 쓰는 보기 */
export function OptionInputs({ options, disabled, onChange }: { options: string[]; disabled?: boolean; onChange: (options: string[]) => void }) {
  return (
    <>
      {options.map((it, i) => (
        <Group key={i} align="end" gap="xs" wrap="nowrap">
          <TextInput label={`보기 ${i + 1}`} maxLength={50} autoComplete="off" disabled={disabled} style={{ flex: 1 }} value={it} onChange={(e) => onChange(options.map((old, at) => (at === i ? e.target.value : old)))} />
          {options.length > MIN && !disabled ? <Button variant="default" aria-label={`보기 ${i + 1} 지우기`} onClick={() => onChange(options.filter((_, at) => at !== i))}>지우기</Button> : null}
        </Group>
      ))}
      {options.length < MAX && !disabled ? <Group><Button variant="default" onClick={() => onChange([...options, ""])}>보기 넣기</Button></Group> : null}
    </>
  );
}
