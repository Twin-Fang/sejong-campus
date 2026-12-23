"use client";

import { useState } from "react";
import { AuthPanel, authStyles as s } from "@/components/AuthShell";
import { Button } from "@/components/Button";
import { LineIcon, ProfileForm } from "@/components/ProfileForm";
import f from "@/components/profile.module.css";
import { StepBar } from "@/components/StepBar";
import type { Profile } from "@/lib/api";
import { entryLabel, entryOf, PROFILE_FIELDS, type FieldKey } from "@/lib/profileFields";

const INFO = "M12 4a8 8 0 1 0 0 16 8 8 0 0 0 0-16zM12 11v5M12 7.8v.1";

/** 온보딩 셋째 단계 "더 알려 주기": 넣고 싶은 것만 넣는 줄 셋과, 줄마다 질문 하나짜리 화면. 아무것도 안 넣고 다음으로 가도 된다. */
export function MoreStep({ values, onChange, onPrev, onNext }: { values: Partial<Profile>; onChange: (next: Partial<Profile>) => void; onPrev: () => void; onNext: () => void }) {
  const [asking, setAsking] = useState<FieldKey | null>(null);
  const steps = <div className={s.steps}><StepBar step={3} total={4} /></div>;
  const field = PROFILE_FIELDS.find((it) => it.key === asking);

  if (field) {
    const entry = entryOf(values, field.key);
    const clear = () => { onChange(Object.fromEntries(Object.entries(values).filter(([key]) => key !== field.key))); setAsking(null); };
    return (
      <AuthPanel screen="step">
        {steps}
        <h1>{field.ask[0]}<br />{field.ask[1]}</h1>
        <p className={`${s.sub} ${s.why}`}><svg className="ic" viewBox="0 0 24 24" aria-hidden="true"><path d={INFO} /></svg><span>{field.why}</span></p>
        <ProfileForm key={field.key} field={field} initial={entry} onSave={(patch) => { onChange({ ...values, ...patch }); setAsking(null); }}>
          {(ready) => (
            <div className={s.foot}>
              <p className={s.nav}>
                <Button className={s.prev} onClick={() => setAsking(null)}>이전</Button>
                <Button variant="main" type="submit" className={f.save} data-off={ready ? undefined : ""}>저장하기</Button>
              </p>
              {entry ? <Button variant="link" onClick={clear}>적은 값 지우기</Button> : null}
            </div>
          )}
        </ProfileForm>
      </AuthPanel>
    );
  }
  const count = PROFILE_FIELDS.filter((it) => entryOf(values, it.key)).length;
  return (
    <AuthPanel screen="step">
      {steps}
      <h1>더 알려 주면<br />바로 확인해 드려요</h1>
      <p className={s.sub}>공지마다 내가 지원할 수 있는지 알려 드려요. 넣고 싶은 것만 넣어도 돼요. 나만 볼 수 있고, 내 정보에서 언제든 고치거나 지울 수 있어요.</p>
      <ul className={f.rows}>
        {PROFILE_FIELDS.map((it) => {
          const entry = entryOf(values, it.key);
          return (
            <li key={it.key} data-on={entry ? "" : undefined}>
              <button type="button" className={f.row} onClick={() => setAsking(it.key)}>
                <LineIcon d={it.icon} />
                <span><b>{it.name}</b><small>{it.why}</small></span>
                <em data-hot={entry ? "" : undefined}>{entry ? entryLabel(it.key, entry) : "넣기"}</em>
              </button>
            </li>
          );
        })}
      </ul>
      <div className={s.foot}>
        <p className={s.nav}>
          <Button className={s.prev} onClick={onPrev}>이전</Button>
          <Button variant="main" onClick={onNext}>{count ? `${count}개 넣었어요 · 다음` : "다음"}</Button>
        </p>
      </div>
    </AuthPanel>
  );
}
