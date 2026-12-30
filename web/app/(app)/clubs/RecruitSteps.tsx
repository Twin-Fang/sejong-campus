import type { RecruitProcess } from "@/lib/api";
import { stepsOf } from "@/lib/interview";
import s from "./recruit.module.css";

/** 뽑는 순서와 지금 단계. onPick을 주면 눌러서 그 단계를 본다 */
export const RecruitSteps = ({ process, current, viewing, onPick }: { process: RecruitProcess; /** 지금 단계. 모두 끝났으면 단계 수와 같다 */ current: number; viewing?: number; onPick?: (step: number) => void }) => (
  <ol className={s.steps} aria-label="뽑는 순서">
    {stepsOf(process).map((label, i) => (
      <li key={label} data-state={i < current ? "done" : i === current ? "now" : undefined} aria-current={!onPick && i === current ? "step" : undefined}>
        {onPick ? <button type="button" aria-pressed={viewing === i} onClick={() => onPick(i)}>{label}</button> : label}
      </li>
    ))}
  </ol>
);
