"use client";

import Link from "next/link";
import { useState } from "react";
import { Button } from "@/components/Button";
import { CategoryIcon } from "@/components/CategoryIcon";
import { Icon } from "@/components/Icon";
import { ProfileForm } from "@/components/ProfileForm";
import f from "@/components/profile.module.css";
import { Skeleton, THREE } from "@/components/Skeleton";
import { SectionFailed } from "@/components/state/AppStates";
import { ApiError, saveProfile, type Activity, type Profile, type Recommended } from "@/lib/api";
import { dueText } from "@/lib/knowledge";
import { useMe, useSetMe } from "@/lib/me";
import { VERDICT_LABEL } from "@/lib/notice";
import { ASKED_FIELDS, entryOf, PROFILE_FIELDS, type FieldKey } from "@/lib/profileFields";
import { localDate } from "@/lib/saves";
import { toast, toastError } from "@/lib/toast";
import { SlotIcon } from "./MeArt";
import s from "./me.module.css";

export type Eligible = Pick<Activity, "eligibleNow" | "unlocks"> & { recommended: Recommended[] };
const TIP: Partial<Record<FieldKey, string>> = { language: "어학 점수를", secondMajor: "복수전공·부전공을" };
const NAME: Record<FieldKey, string> = { gpa: "평점", language: "어학 점수", secondMajor: "복수·부전공" };

/** 맨 위: 지금 지원할 수 있는 공지의 수, 그 근거인 내 조건, 그 공지들. asked는 다른 화면의 "넣기"가 주소로 고른 칸이다. */
export function EligibleNow({ found, failed, asked }: { found: Eligible | null; failed: string; asked: FieldKey | null }) {
  const me = useMe();
  // undefined는 아직 아무 칸도 누르지 않은 때라 주소가 고른 칸을 편다
  const [picked, setPicked] = useState<FieldKey | null | undefined>(undefined);
  const editing = picked === undefined ? asked : picked;
  const blank = ASKED_FIELDS.find((field) => !entryOf(me, field.key));
  const more = blank && found ? found.unlocks[blank.key] : 0;
  return (
    <section>
      <p className={s.who}>{me.name} · {me.major}</p>
      <h1 className={s.head} aria-live="polite">
        {found?.eligibleNow ? <>지금 <em key={found.eligibleNow}>{found.eligibleNow}건</em>에<br />지원할 수 있어요</>
          : found ? <>맞는 공지가 올라오면<br />여기에 보여요</>
          : failed ? <>지원할 수 있는 공지를<br />불러오지 못했어요</>
          : <><Skeleton w="5em" /><br /><Skeleton w="7em" /></>}
      </h1>
      <ul className={s.slots} aria-label="내 조건">
        <li><div className={s.slot}><SlotIcon name="grade" /><small>학년</small><b>{me.grade}학년</b></div></li>
        {PROFILE_FIELDS.map(({ key }) => {
          const entry = entryOf(me, key);
          return (
            <li key={key}>
              {/* 빈 칸이 여럿이어도 먼저 채울 칸 하나만 강조한다. 평점은 적지 않고 학교 성적을 받으러 간다 */}
              <button type="button" className={s.slot} aria-expanded={editing === key} data-next={key === blank?.key ? "" : undefined} data-empty={entry ? undefined : ""} onClick={() => { if (key === "gpa" && !entry) location.hash = "grades"; else setPicked(editing === key ? null : key); }}>
                <SlotIcon name={key} empty={!entry} /><small>{entry?.kind || NAME[key]}</small><b data-long={entry && entry.value.length > 4 ? "" : undefined}>{entry?.value ?? (key === "gpa" ? "받기" : "넣기")}</b>
              </button>
            </li>
          );
        })}
      </ul>
      {editing ? <EditSlot key={editing} field={editing} onClose={() => setPicked(null)} />
        : blank ? <p className={s.tip}>{more > 0 ? `${TIP[blank.key]} 넣으면 ${more}건을 더 확인해 드려요.` : blank.why}</p> : null}
      {found ? <Notices found={found} /> : failed ? <SectionFailed message={failed} /> : (
        <ul className={s.notices} inert>{THREE.map((i) => <li key={i}><a><Skeleton w="28px" h="28px" /><span><b><Skeleton w="80%" /></b><small><Skeleton w="60%" /></small></span></a></li>)}</ul>
      )}
    </section>
  );
}

function EditSlot({ field: key, onClose }: { field: FieldKey; onClose: () => void }) {
  const me = useMe(), setMe = useSetMe();
  const [busy, setBusy] = useState(false);
  const field = PROFILE_FIELDS.find((it) => it.key === key)!, entry = entryOf(me, key);
  const fromSchool = key === "gpa" && me.gpaFromSchool;

  async function save(patch: Partial<Profile>, done: string) {
    if (busy) return;
    setBusy(true);
    try {
      setMe(await saveProfile(patch));
      toast(done);
      onClose();
    } catch (err) {
      toastError(err instanceof ApiError ? err.message : "지금은 저장하지 못했어요. 잠시 뒤 다시 시도해 주세요.");
      setBusy(false);
    }
  }
  return (
    <div className={s.edit}>
      <h2>{key === "gpa" ? field.name : field.ask.join(" ")}</h2>
      <p>{fromSchool ? "학교에서 받은 성적으로 채웠어요. 다르면 고칠 수 있어요." : field.why}</p>
      <ProfileForm field={field} initial={entry} major={me.major} onSave={(patch) => save(patch, "저장했어요")}>
        {(ready) => (
          <>
            <p className={s.editActs}>
              <Button onClick={onClose}>닫기</Button>
              <Button variant="main" type="submit" className={f.save} data-off={ready ? undefined : ""}>저장하기</Button>
            </p>
            {entry && !fromSchool ? <Button variant="link" onClick={() => save({ [key]: null }, "적은 값을 지웠어요")}>{key === "gpa" ? "지우고 학교 성적 쓰기" : "적은 값 지우기"}</Button> : null}
          </>
        )}
      </ProfileForm>
    </div>
  );
}

function Notices({ found: { eligibleNow, recommended } }: { found: Eligible }) {
  const [today] = useState(() => localDate());
  // 마감이 가까운 순서. 마감일을 모르는 공지는 뒤로 간다
  const rows = [...recommended].sort((a, b) => (a.applyEnd ?? "9999").localeCompare(b.applyEnd ?? "9999"));
  const can = rows.filter((r) => r.verdict === "ELIGIBLE"), check = rows.filter((r) => r.verdict === "CHECK");
  const list = (items: Recommended[]) => <ul className={s.notices}>{items.map((r) => <Notice key={r.id} row={r} today={today} />)}</ul>;
  return (
    <>
      {/* 추천은 5건까지만 와서, 전체 수보다 적으면 일부라고 알린다 */}
      {can.length > 0 && can.length < eligibleNow ? <p className={s.first}>먼저 볼 공지 {can.length}건</p> : null}
      {can.length ? list(can) : eligibleNow === 0 ? (
        <ul className={s.notices}><li><Link href="/"><Icon name="search" /><span><b>궁금한 공지 물어보기</b><small>조건이 달라도 공지는 모두 찾아볼 수 있어요</small></span><Icon name="arrow" size={20} /></Link></li></ul>
      ) : null}
      {check.length ? <details className={s.more}><summary>확인이 필요한 공지 {check.length}건<Icon name="down" size={20} /></summary>{list(check)}</details> : null}
    </>
  );
}

function Notice({ row, today }: { row: Recommended; today: string }) {
  const texts = (result: "MATCH" | "UNKNOWN") => row.preview.filter((c) => c.result === result).map((c) => c.text).join(", ");
  const match = texts("MATCH"), unknown = texts("UNKNOWN");
  const why = row.verdict === "ELIGIBLE" ? match && `${match} 조건이 맞아요` : unknown && `확인할 조건: ${unknown}`;
  return (
    <li>
      <Link href={`/notices/${row.id}`}>
        <CategoryIcon code={row.category} />
        <span><b>{row.title}</b><small>{why || VERDICT_LABEL[row.verdict]}</small></span>
        <em data-plain={row.applyEnd ? undefined : ""}>{dueText(row.applyEnd, today)}</em>
      </Link>
    </li>
  );
}
