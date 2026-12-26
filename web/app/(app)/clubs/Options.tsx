import { Button } from "@/components/Button";
import { TextField } from "@/components/TextField";
import s from "./clubs.module.css";

const MIN = 2, MAX = 10;

/** 보기가 2개 이상이고 모두 채웠고 서로 다른지 */
export const areOptionsReady = (options: string[]) => options.every((it) => it.trim()) && new Set(options.map((it) => it.trim())).size === options.length;

/** 보기 2개부터 10개까지. 투표와 지원서의 고르는 질문이 함께 쓴다 */
export function Options({ options, disabled, onChange }: { options: string[]; disabled?: boolean; onChange: (options: string[]) => void }) {
  return (
    <>
      {options.map((it, i) => (
        <div key={i} className={s.choice}>
          <TextField label={`보기 ${i + 1}`} maxLength={50} autoComplete="off" disabled={disabled} value={it} onChange={(e) => onChange(options.map((old, at) => (at === i ? e.target.value : old)))} />
          {options.length > MIN && !disabled ? <Button aria-label={`보기 ${i + 1} 지우기`} onClick={() => onChange(options.filter((_, at) => at !== i))}>지우기</Button> : null}
        </div>
      ))}
      {options.length < MAX && !disabled ? <div className={s.acts}><Button onClick={() => onChange([...options, ""])}>보기 넣기</Button></div> : null}
    </>
  );
}
