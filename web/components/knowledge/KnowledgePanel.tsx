"use client";

import Link from "next/link";
import { useState } from "react";
import { Chip } from "@/components/Chip";
import { TextField } from "@/components/TextField";
import { ApiError, saveProfile, type Me, type NoticeDetail } from "@/lib/api";
import { interestLabel } from "@/lib/interests";
import { dueText, isClosed, reusableOf, type Hub, type Leaf, type Lens, type Need } from "@/lib/knowledge";
import { daysLeft, RESULT_LABEL } from "@/lib/notice";
import { checkEntry, PROFILE_FIELDS, toProfile } from "@/lib/profileFields";
import { toastError } from "@/lib/toast";
import m from "@/app/(app)/map/map.module.css";
import s from "@/app/(app)/knowledge/knowledge.module.css";

const MARK = { MATCH: "M5 12.5l4.5 4.5L19 7.5", MISMATCH: "M7 7l10 10M17 7L7 17", UNKNOWN: "M9 9.2a3 3 0 1 1 4.3 2.7c-.8.4-1.3 1-1.3 1.9M12 17.6v.1" };
const DOC = "M7 3h7l4 4v14H7zM14 3v4h4M10 12h5M10 16h5";
const Mark = ({ d }: { d: string }) => <svg viewBox="0 0 24 24" aria-hidden="true"><path d={d} /></svg>;

type Props = {
  lens: Lens; hubs: Hub[]; leaves: Leaf[]; selected: string | null; today: string;
  details: ReadonlyMap<string, NoticeDetail | null>;
  onPick: (id: string | null) => void;
  onToggleSave: (leaf: Leaf) => void;
  onProfile: (me: Me) => void;
};

/** 왼쪽 패널(휴대폰에서는 바텀시트)의 내용: 요약, 고른 묶음, 고른 공지, 점수 넣기. */
export function KnowledgePanel(props: Props) {
  const { lens, hubs, leaves, selected, today, onPick } = props;
  const leaf = leaves.find((l) => l.id === selected), hub = hubs.find((h) => h.id === selected);

  const rows = (list: Leaf[]) => [...list].sort((a, b) => (a.applyEnd ?? "9").localeCompare(b.applyEnd ?? "9")).map((l) => (
    <button key={l.id} type="button" className={`${m.row} ${s.row}`} onClick={() => onPick(l.id)}>
      <b data-gray={l.applyEnd === null || isClosed(l, today) ? "" : undefined}>{dueText(l.applyEnd, today)}</b>
      <span>{l.short}<small>{l.kind === "SAVED" ? "저장한 공지" : "열어 본 공지"}</small></span>
    </button>
  ));
  const of = (ids: string[]) => leaves.filter((l) => ids.includes(l.id));
  const back = <button type="button" className={m.back} onClick={() => onPick(null)}>‹ 모두 보기</button>;

  if (leaf) return <NoticeView {...props} leaf={leaf} back={back} rows={rows} />;
  if (hub?.need === "gpa") {
    return (
      <>{back}<h2>학교 성적을 받아 주세요</h2>
        <p className={m.sub}>직전 학기 평점이 필요한 공지 {hub.ids.length}건을 바로 확인해 드려요.</p>
        <div className={s.act}><Link href="/me#gpa">성적 받기</Link></div>
        <h3>기다리는 공지</h3>{rows(of(hub.ids))}</>
    );
  }
  if (hub?.need) return <NeedForm key={hub.id} need={hub.need} count={hub.ids.length} back={back} onProfile={props.onProfile}><h3>기다리는 공지</h3>{rows(of(hub.ids))}</NeedForm>;
  if (hub) {
    return (
      <>{back}<h2>{hub.label}</h2>
        <p className={m.sub}>{hub.id.startsWith("doc-") && hub.on ? `이 서류를 ${hub.ids.length}건에 낼 수 있어요.` : `${hub.ids.length}건을 모았어요.`}</p>
        {rows(of(hub.ids))}</>
    );
  }

  const fresh = leaves.filter((l) => l.fresh).length;
  const soon = leaves.filter((l) => l.applyEnd !== null && daysLeft(l.applyEnd, today) >= 0 && daysLeft(l.applyEnd, today) <= 7);
  return (
    <>
      <h2>내 브레인</h2>
      <p className={m.sub}>공지 {leaves.length}건이 붙었어요.{fresh > 0 ? ` ${fresh}건은 지난 방문 뒤 새로 붙었어요.` : ""}</p>
      <p className={s.say}>{headline(lens, hubs, leaves)}</p>
      <p className={s.key}><span data-k="SAVED">저장한 공지</span><span>열어 본 공지</span><span data-k="new">새로 붙음</span></p>
      {lens === "interest"
        ? soon.length > 0 ? <><h3>곧 마감해요</h3>{rows(soon)}</> : null
        : hubs.map((h) => <section key={h.id}><h3>{h.label} {h.ids.length}</h3>{rows(of(h.ids))}</section>)}
    </>
  );
}

function headline(lens: Lens, hubs: Hub[], leaves: Leaf[]) {
  const count = (id: string) => hubs.find((h) => h.id === id)?.ids.length ?? 0;
  if (lens === "interest") {
    const top = [...hubs].sort((a, b) => b.ids.length - a.ids.length)[0];
    return top?.ids.length ? `${top.label}에 ${top.ids.length}건으로 가장 많이 모였어요.` : "";
  }
  if (lens === "fit") {
    const need = new Set(hubs.filter((h) => h.need).flatMap((h) => h.ids)).size;
    if (need) return `내 점수를 넣으면 ${need}건을 더 확인해 드려요.`;
    return count("fit-yes") ? `${count("fit-yes")}건에 지원할 수 있어요.` : "지원 조건을 공지마다 확인했어요.";
  }
  if (lens === "docs") {
    const shared = hubs.filter((h) => h.on);
    return shared.length ? `서류 ${shared.length}가지를 준비하면 ${new Set(shared.flatMap((h) => h.ids)).size}곳에 낼 수 있어요.` : "공지마다 낼 서류를 모았어요.";
  }
  const today = count("due-today"), week = today + count("due-week");
  return today ? `오늘 마감이 ${today}건이에요.` : week ? `7일 안에 ${week}건이 마감해요.` : leaves.length ? "급하게 마감하는 공지는 없어요." : "";
}

type NoticeProps = Props & { leaf: Leaf; back: React.ReactNode; rows: (list: Leaf[]) => React.ReactNode };
function NoticeView({ leaf, back, rows, leaves, details, today, onToggleSave }: NoticeProps) {
  const detail = details.get(leaf.id), closed = isClosed(leaf, today, detail ?? undefined);
  const conds = detail?.eligibility.flatMap((g) => g.conditions.map((c) => ({ ...c, program: g.program }))) ?? [];
  const docs = reusableOf(detail?.submissions ?? []);
  const same = leaves.filter((l) => l.id !== leaf.id && !isClosed(l, today, details.get(l.id) ?? undefined) && reusableOf(details.get(l.id)?.submissions ?? []).some((d) => docs.includes(d)));
  return (
    <>
      {back}
      <h2>{leaf.title}</h2>
      <p className={m.sub}>{interestLabel(leaf.category)} · {closed ? "마감됐어요" : dueText(leaf.applyEnd, today)}</p>
      {detail === undefined ? <p className={m.none}>찾고 있어요</p> : null}
      {detail === null ? <p className={m.none}>지금은 지원 조건을 확인하지 못했어요. 잠시 뒤 다시 시도해 주세요.</p> : null}
      {detail ? (
        <>
          <h3>지원 조건</h3>
          {conds.length === 0 ? <p className={m.none}>{detail.analyzed === false ? "지원 조건을 아직 확인하지 못했어요" : "원문에 지원 조건이 따로 적혀 있지 않아요"}</p> : null}
          {conds.map((c, i) => {
            const result = closed ? "UNKNOWN" : c.result ?? "UNKNOWN";
            return <div key={i} className={s.cond} data-r={result}><Mark d={MARK[result]} /><div>{c.text}<small>{c.program ? `${c.program} · ` : ""}{RESULT_LABEL[result]}</small></div></div>;
          })}
          {detail.submissions.length > 0 ? <><h3>낼 서류</h3>{detail.submissions.map((d, i) => <div key={i} className={s.cond}><Mark d={DOC} /><div>{d}</div></div>)}</> : null}
          {same.length > 0 ? <><h3>같은 서류를 내는 공지</h3>{rows(same)}</> : null}
        </>
      ) : null}
      <div className={s.act}>
        <Link href={`/notices/${leaf.id}`}>공지 자세히 보기</Link>
        <button type="button" className={s.weak} aria-pressed={leaf.kind === "SAVED"} onClick={() => onToggleSave(leaf)}>{leaf.kind === "SAVED" ? "저장했어요" : "저장하기"}</button>
      </div>
    </>
  );
}

function NeedForm({ need, count, back, onProfile, children }: { need: Need; count: number; back: React.ReactNode; onProfile: (me: Me) => void; children: React.ReactNode }) {
  const field = PROFILE_FIELDS.find((f) => f.key === need)!;
  const [value, setValue] = useState(""), [kind, setKind] = useState(""), [busy, setBusy] = useState(false);
  async function submit(e: React.FormEvent) {
    e.preventDefault();
    const entry = { value: value.trim(), kind }, problem = checkEntry(need, entry);
    if (problem) return toastError(problem);
    setBusy(true);
    try {
      onProfile(await saveProfile(toProfile(need, entry)));
    } catch (err) {
      toastError(err instanceof ApiError ? err.message : "지금은 저장하지 못했어요. 잠시 뒤 다시 시도해 주세요.");
      setBusy(false);
    }
  }
  return (
    <>
      {back}
      <h2>어학 점수를 알려 주세요</h2>
      <p className={m.sub}>이 점수가 필요한 공지 {count}건을 바로 확인해 드려요.</p>
      <form noValidate onSubmit={submit}>
        {field.kinds.length > 0 ? <div className={s.chips} role="group" aria-label="시험">{field.kinds.map((k) => <Chip key={k} selected={kind === k} onClick={() => setKind(k)}>{k}</Chip>)}</div> : null}
        <TextField className={s.input} label={field.name} inputMode={field.inputMode === "text" ? "text" : field.inputMode} placeholder={field.placeholder} value={value} onChange={(e) => setValue(e.target.value)} />
        <div className={s.act}><button type="submit" disabled={busy}>저장하기</button></div>
      </form>
      {children}
    </>
  );
}
