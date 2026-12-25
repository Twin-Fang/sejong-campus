"use client";

import { useRouter } from "next/navigation";
import { useEffect, useState } from "react";
import { BackLink } from "@/components/BackLink";
import { Button } from "@/components/Button";
import { Chip } from "@/components/Chip";
import { AttachmentField } from "@/components/community/AttachmentField";
import c from "@/components/community/community.module.css";
import m from "@/components/market/market.module.css";
import { LeaveGuard } from "@/components/LeaveGuard";
import { SectionFailed } from "@/components/state/AppStates";
import { TextField } from "@/components/TextField";
import { createLabPost, getProfessors, putLabPost, type AuthorDisplay, type LabPostDetail, type LabPostType, type LabTarget, type Professor } from "@/lib/api";
import { attempt, DISPLAYS, myLabel, reasonOf } from "@/lib/community";
import { useKept } from "@/lib/kept";
import { RECRUITS, TARGETS, TYPES } from "@/lib/labpost";
import { useMe } from "@/lib/me";
import s from "./labpost.module.css";

const SHOWN_LABS = 6, MAX_FIELD = 200;
// 연구실을 사칭하기 어렵게 익명은 고를 수 없다. 서버도 막는다
const NAMED = DISPLAYS.filter((it) => it.value !== "ANONYMOUS");
type Lab = Pick<Professor, "name" | "departments"> & { id: string | null };

/** 연구실 글쓰기와 고치기. detail을 주면 고친다. labId를 주면 그 연구실을 고른 채로 시작한다. */
export function LabPostForm({ detail, labId }: { detail?: LabPostDetail; labId?: string | null }) {
  const me = useMe(), router = useRouter(), old = detail?.post;
  const [professors, setProfessors] = useState<Professor[]>([]), [finding, setFinding] = useState("");
  // 교수가 목록에서 빠진 글은 id가 null이고, 그대로 올리면 서버가 연구실을 바꾸지 않는다
  const [labsError, setLabsError] = useState(""), [tries, setTries] = useState(0);
  const [lab, setLab] = useKept<Lab | null>("lab", old ? { id: old.professorKey, name: old.professorName, departments: old.departments } : null);
  const [type, setType] = useKept<LabPostType>("type", old?.type ?? "RECRUIT"), [title, setTitle] = useKept("title", old?.title ?? ""), [field, setField] = useKept("field", old?.researchField ?? "");
  const [targets, setTargets] = useKept<LabTarget[]>("targets", old?.targets ?? []), [startsOn, setStartsOn] = useKept("startsOn", old?.startsOn ?? ""), [endsOn, setEndsOn] = useKept("endsOn", old?.endsOn ?? "");
  const [applyMethod, setApplyMethod] = useKept("applyMethod", detail?.applyMethod ?? ""), [content, setContent] = useKept("content", detail?.content ?? "");
  const [files, setFiles] = useKept("files", detail?.files ?? []), [display, setDisplay] = useKept<AuthorDisplay>("display", "PARTIAL");
  const [uploading, setUploading] = useState(false), [sending, setSending] = useState(false);
  function pick(found: Professor) {
    setLab(found);
    setField(found.researchField.slice(0, MAX_FIELD));
  }
  useEffect(() => {
    getProfessors().then((all) => {
      setProfessors(all);
      const found = all.find((p) => p.id === labId);
      if (found) pick(found);
    }, (err) => setLabsError(reasonOf(err)));
    // eslint-disable-next-line react-hooks/exhaustive-deps -- pick은 값을 바꾸기만 해서 그릴 때마다 새로 부를 까닭이 없다
  }, [labId, tries]);

  const recruiting = type === "RECRUIT", disordered = recruiting && !!startsOn && !!endsOn && endsOn < startsOn;
  const missing = [!lab && "연구실", !title.trim() && "제목", recruiting && !targets.length && "모집 대상", recruiting && !applyMethod.trim() && "지원 방법", !content.trim() && "내용"].filter(Boolean);
  const ready = !missing.length && !disordered && !uploading && !sending;
  const words = finding.trim().toLowerCase().split(/\s+/);
  const labs = finding.trim() ? professors.filter((p) => { const text = `${p.name} ${p.departments.join(" ")}`.toLowerCase(); return words.every((word) => text.includes(word)); }) : [];

  async function send(e: React.FormEvent) {
    e.preventDefault();
    if (!ready || !lab) return;
    setSending(true);
    const body = {
      type, title, content, professorKey: lab.id, researchField: field, fileIds: files.map((f) => f.id),
      ...(recruiting ? { targets, startsOn: startsOn || null, endsOn: endsOn || null, applyMethod } : { targets: [], startsOn: null, endsOn: null, applyMethod: "" }),
    };
    let id = old?.id;
    const ok = await attempt(async () => {
      if (id) await putLabPost(id, body);
      else ({ id } = await createLabPost({ ...body, authorDisplay: display }));
    });
    if (ok) router.replace(`${RECRUITS}/${id}`);
    else setSending(false);
  }
  return (
    <form className={`${c.form} ${m.form}`} onSubmit={send}>
      {/* 연구분야는 연구실을 고르면 저절로 채워져 고칠 때만 견준다 */}
      <LeaveGuard now={[title, applyMethod, content, startsOn, endsOn, files, old && [type, lab?.id, field, targets]]}
        from={[old?.title ?? "", detail?.applyMethod ?? "", detail?.content ?? "", old?.startsOn ?? "", old?.endsOn ?? "", detail?.files ?? [], old && [old.type, old.professorKey, old.researchField ?? "", old.targets]]} />
      <BackLink className={`${c.back} hit`} />
      <h1>{detail ? "연구실 글 고치기" : "연구실 글쓰기"}</h1>
      <h2>어떤 글이에요?</h2>
      <div className={m.picks} role="group" aria-label="글 종류 고르기">{TYPES.map((it) => <Chip key={it.value} selected={it.value === type} onClick={() => setType(it.value)}>{it.label}</Chip>)}</div>
      {lab ? (
        <>
          <h2>연구실</h2>
          <div className={s.picked}><span>{lab.name} 교수<small>{lab.departments.join(", ")}</small></span><Button onClick={() => { setLab(null); setFinding(""); }}>다시 고르기</Button></div>
        </>
      ) : labsError ? <SectionFailed message={`연구실을 불러오지 못했어요. ${labsError}`} onRetry={() => { setLabsError(""); setTries((n) => n + 1); }} /> : (
        <>
          <TextField label="연구실" type="search" placeholder="교수 이름이나 학과로 찾아보세요" maxLength={40} autoComplete="off" value={finding} onChange={(e) => setFinding(e.target.value)} onKeyDown={(e) => { if (e.key === "Enter") e.preventDefault(); }} />
          {labs.length ? <ul className={s.labs} aria-label="찾은 연구실">{labs.slice(0, SHOWN_LABS).map((p) => <li key={p.id}><button type="button" onClick={() => pick(p)}>{p.name} {p.position}<small>{p.departments.join(", ")}</small></button></li>)}</ul> : null}
          {labs.length > SHOWN_LABS ? <p className={m.tip}>{labs.length}명을 찾았어요. 이름을 더 적으면 좁혀져요.</p> : null}
          {finding.trim() && professors.length && !labs.length ? <p className={m.tip}>맞는 연구실을 찾지 못했어요. 다른 낱말로 찾아보세요.</p> : null}
        </>
      )}
      <TextField label="연구분야 (안 적어도 돼요)" maxLength={MAX_FIELD} value={field} onChange={(e) => setField(e.target.value)} />
      <TextField label="제목" maxLength={100} value={title} onChange={(e) => setTitle(e.target.value)} />
      {recruiting ? (
        <>
          <h2>모집 대상 (여러 개 고를 수 있어요)</h2>
          <div className={m.picks} role="group" aria-label="모집 대상 고르기">{TARGETS.map(({ value, label }) => <Chip key={value} selected={targets.includes(value)} onClick={() => setTargets(targets.includes(value) ? targets.filter((it) => it !== value) : [...targets, value])}>{label}</Chip>)}</div>
          <div className={s.dates}>
            <TextField label="모집 시작일" type="date" max="9999-12-31" value={startsOn} onChange={(e) => setStartsOn(e.target.value)} />
            <TextField label="모집 마감일" type="date" max="9999-12-31" value={endsOn} onChange={(e) => setEndsOn(e.target.value)} />
          </div>
          {disordered ? <p className={m.error} role="alert">마감일은 시작일과 같거나 그 뒤로 골라 주세요.</p> : null}
          <p className={m.tip}>마감일을 비우면 상시 모집으로 보여요.</p>
          <label className={m.area}>지원 방법<textarea placeholder="예: 이메일로 자기소개를 보내 주세요" maxLength={500} rows={3} value={applyMethod} onChange={(e) => setApplyMethod(e.target.value)} /></label>
          <p className={m.tip}>지원 방법에 적은 이메일과 전화번호는 로그인한 학생에게 보여요.</p>
        </>
      ) : null}
      <label className={m.area}>내용<textarea placeholder={recruiting ? "하는 일과 바라는 점을 적어 주세요" : "연구실에서 알리고 싶은 소식을 적어 주세요"} maxLength={10000} rows={8} value={content} onChange={(e) => setContent(e.target.value)} /></label>
      <AttachmentField files={files} onChange={setFiles} onBusy={setUploading} />
      {detail ? null : (
        <section className={c.display}>
          <h2>이름을 어떻게 보여 줄까요?</h2>
          <div className={c.seg} role="group" aria-label="이름 표시 고르기">{NAMED.map((it) => <button key={it.value} type="button" aria-pressed={it.value === display} onClick={() => setDisplay(it.value)}>{it.label}</button>)}</div>
          <b>{myLabel(me, display)}</b>
          <p>누가 올렸는지 알 수 있게 익명으로는 올릴 수 없어요. 올린 뒤에는 바꿀 수 없어요.</p>
        </section>
      )}
      {missing.length ? <p className={m.tip} role="status">아직 비어 있어요: {missing.join(", ")}</p> : null}
      <div className={c.dock}><Button type="submit" variant="main" disabled={!ready}>{sending ? "올리고 있어요" : detail ? "고친 내용 올리기" : "올리기"}</Button></div>
    </form>
  );
}
