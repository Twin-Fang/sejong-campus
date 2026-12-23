"use client";

import { useEffect, useRef, useState } from "react";
import s from "@/app/(app)/account.module.css";
import { Button } from "@/components/Button";
import { LineIcon, ProfileForm } from "@/components/ProfileForm";
import f from "@/components/profile.module.css";
import { ApiError, saveProfile, type Profile } from "@/lib/api";
import { useMe, useSetMe } from "@/lib/me";
import { entryLabel, entryOf, PROFILE_FIELDS, type FieldKey } from "@/lib/profileFields";
import { toast } from "@/lib/toast";

/** 지원 자격을 확인할 때 쓰는 정보: 줄을 누르면 그 아래에 입력 칸이 펴진다. 다른 화면의 "넣기"가 /me#profile로 온다. */
export function ProfileSection() {
  const me = useMe(), setMe = useSetMe();
  const [editing, setEditing] = useState<FieldKey | null>(null);
  const [busy, setBusy] = useState(false);
  const ref = useRef<HTMLElement>(null);
  // 로그인 확인이 끝난 뒤에야 그려져서, 주소의 #profile은 브라우저 대신 여기서 찾아간다
  useEffect(() => { if (location.hash === "#profile") ref.current?.scrollIntoView(); }, []);

  async function save(patch: Partial<Profile>, done: string) {
    if (busy) return;
    setBusy(true);
    try {
      setMe(await saveProfile(patch));
      setEditing(null);
      toast(done);
    } catch (err) {
      toast(err instanceof ApiError ? err.message : "지금은 저장하지 못했어요. 잠시 뒤 다시 시도해 주세요.");
    } finally {
      setBusy(false);
    }
  }
  return (
    <section className={s.sec} id="profile" ref={ref}>
      <h2>지원 자격을 확인할 때 쓰는 정보</h2>
      <p className={s.sub}>내가 적은 값이에요. 나만 볼 수 있어요.</p>
      <ul className={f.rows}>
        {PROFILE_FIELDS.map((field) => {
          const entry = entryOf(me, field.key), open = editing === field.key;
          return (
            <li key={field.key} data-on={entry ? "" : undefined}>
              <button type="button" className={f.row} aria-expanded={open} onClick={() => setEditing(open ? null : field.key)}>
                <LineIcon d={field.icon} />
                <span><b>{field.name}</b><small>{entry ? entryLabel(field.key, entry) : field.why}</small></span>
                <em data-hot={entry ? undefined : ""}>{entry ? "고치기" : "넣기"}</em>
              </button>
              {open ? (
                <div className={s.edit}>
                  <ProfileForm field={field} initial={entry} major={me.major} onSave={(patch) => save(patch, "저장했어요")}>
                    {(ready) => (
                      <>
                        <p className={s.editActs}>
                          <Button onClick={() => setEditing(null)}>닫기</Button>
                          <Button variant="main" type="submit" className={f.save} data-off={ready ? undefined : ""}>저장하기</Button>
                        </p>
                        {entry ? <Button variant="link" onClick={() => save({ [field.key]: null }, "적은 값을 지웠어요")}>적은 값 지우기</Button> : null}
                      </>
                    )}
                  </ProfileForm>
                </div>
              ) : null}
            </li>
          );
        })}
      </ul>
    </section>
  );
}
