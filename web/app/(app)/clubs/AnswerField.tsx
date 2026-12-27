import m from "@/components/market/market.module.css";
import { TextField } from "@/components/TextField";
import type { RecruitQuestion } from "@/lib/api";
import s from "./clubs.module.css";
import { PhotoPick } from "./PhotoPick";

/** 질문 하나에 답하는 칸 */
export function AnswerField({ question: { id, content, kind, options, required }, values, onChange }: { question: RecruitQuestion; values: string[]; onChange: (values: string[]) => void }) {
  const label = required ? content : `${content} (답하지 않아도 돼요)`, write = (text: string) => onChange(text ? [text] : []);
  if (kind === "SHORT_TEXT") return <TextField label={label} maxLength={100} value={values[0] ?? ""} onChange={(e) => write(e.target.value)} />;
  if (kind === "LONG_TEXT") return <label className={m.area}>{label}<textarea rows={6} maxLength={1000} value={values[0] ?? ""} onChange={(e) => write(e.target.value)} /></label>;
  if (kind === "PHOTO") return <div style={{ marginTop: 20 }}><p className={s.label}>{label}</p><PhotoPick label="사진" purpose="CLUB_EVENT_PHOTO" fileId={values[0] ?? null} onChange={(fileId) => onChange(fileId ? [fileId] : [])} /></div>;
  // 꼭 답하지 않아도 되는 질문은 고른 것을 다시 풀 수 있어야 해서 라디오 대신 체크로 둔다
  const many = kind === "MULTIPLE_CHOICE";
  return (
    <fieldset className={s.options} style={{ marginTop: 20 }}>
      <legend>{label}{many ? " · 여러 개 고를 수 있어요" : required ? "" : " · 하나만 고를 수 있어요"}</legend>
      {options.map((it) => <label key={it} className={s.option}><input type={many || !required ? "checkbox" : "radio"} name={id} checked={values.includes(it)} onChange={(e) => onChange(!e.target.checked ? values.filter((value) => value !== it) : many ? [...values, it] : [it])} /><span>{it}</span></label>)}
    </fieldset>
  );
}
