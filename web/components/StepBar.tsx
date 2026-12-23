import s from "./ui.module.css";

export function StepBar({ step, total }: { step: number; total: number }) {
  return (
    <div className={s.steps} role="img" aria-label={`${total}단계 중 ${step}단계`}>
      {Array.from({ length: total }, (_, i) => <span key={i} data-on={i < step ? "" : undefined} />)}
    </div>
  );
}
