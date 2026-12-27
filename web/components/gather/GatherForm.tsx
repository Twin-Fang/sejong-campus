"use client";

import Link from "next/link";
import { useRouter } from "next/navigation";
import { useState, type ReactNode } from "react";
import { useGoBack } from "@/components/BackLink";
import { Button } from "@/components/Button";
import { Chip } from "@/components/Chip";
import c from "@/components/community/community.module.css";
import { Icon, type IconName } from "@/components/Icon";
import { useAskLeave } from "@/components/LeaveGuard";
import m from "@/components/market/market.module.css";
import t from "@/components/market/trade.module.css";
import { Skeleton } from "@/components/Skeleton";
import { SectionFailed } from "@/components/state/AppStates";
import { StepBar } from "@/components/StepBar";
import { TextField } from "@/components/TextField";
import ui from "@/components/ui.module.css";
import { createGathering, getCourseChats, getSimilarTaxis, getTaxiPlaces, joinGathering, putGathering, type GatherDetail, type Gathering, type GatherInput, type GatherType } from "@/lib/api";
import { attempt } from "@/lib/community";
import { GATHER, kindOf, KINDS } from "@/lib/gather";
import { useKept } from "@/lib/kept";
import { toast } from "@/lib/toast";
import { useLoad } from "@/lib/useLoad";
import { seoulTime, whenLabel } from "@/lib/when";
import { FareNote, Shares } from "./Fare";
import { Counter, dayAfter, DayTime, PlacePicker } from "./Fields";
import { TaxiRow } from "./GatherRow";
import s from "./gather.module.css";

type Step = "when" | "route" | "ride" | "similar" | "seats" | "roles" | "course" | "place" | "words" | "how";
/** when은 만나는 시각, until은 모집을 마치는 날이다 */
type Draft = Omit<GatherInput, "type" | "deadline" | "fare"> & { type: GatherType | null; when: string; until: string; fare: string };

const MAX_PEOPLE = 100, MAX_TAXI = 4, TAXI_DAYS = 7, MAX_DAYS = 364, MAX_FARE = 1_000_000, MAX_ROLES = 10;
const ROLES: Partial<Record<GatherType, string[]>> = { PROJECT: ["기획", "디자인", "개발", "영상", "발표"], CONTEST: ["기획", "디자인", "개발", "영상", "발표"] };
const FLOWS: Record<GatherType, Step[]> = {
  MEAL: ["when", "words", "how"], HOBBY: ["when", "words", "how"], TAXI: ["route", "ride", "similar", "seats"], PROJECT: ["roles", "words", "how"], CONTEST: ["roles", "words", "how"],
  COURSE: ["course", "words", "how"], STUDY: ["place", "words", "how"], ETC: ["place", "words", "how"],
};
/** 넓은 화면의 왼쪽에 보이는 단계 이름 */
const NAMES: Record<Step, { label: string; icon: IconName }> = {
  when: { label: "때와 곳", icon: "clock" }, route: { label: "어디서 어디로", icon: "map" }, ride: { label: "떠나는 때와 만나는 곳", icon: "clock" }, similar: { label: "비슷한 글", icon: "taxi" }, seats: { label: "인원과 예상 요금", icon: "people" },
  roles: { label: "찾는 역할", icon: "people" }, course: { label: "과목", icon: "cap" }, place: { label: "모이는 때와 곳", icon: "pin" }, words: { label: "제목과 소개", icon: "board" }, how: { label: "모으는 방법", icon: "check" },
};
const EXAMPLES: Record<GatherType, { title: string; content: string }> = {
  MEAL: { title: "학생회관에서 점심 먹어요", content: "어디에서 만날지, 어떤 자리인지 적어 주세요" }, HOBBY: { title: "운동장에서 가볍게 달려요", content: "어떻게 할지, 준비할 것이 있는지 적어 주세요" },
  PROJECT: { title: "캠퍼스 분실물 앱 같이 만들어요", content: "무엇을 언제까지 만들지, 얼마나 자주 만날지 적어 주세요" }, CONTEST: { title: "공공데이터 공모전 나가요", content: "어떤 공모전이고 무엇을 해보고 싶은지 적어 주세요" },
  STUDY: { title: "겨울방학 토익 스터디", content: "무엇을 어떻게 공부할지 적어 주세요" }, COURSE: { title: "운영체제 발표 팀플 같이 해요", content: "어떤 과제이고 어떻게 나눌지 적어 주세요" },
  ETC: { title: "주말 벼룩시장 같이 가요", content: "무엇을 같이 할지 적어 주세요" }, TAXI: { title: "", content: "" },
};
const iso = (seoul: string) => new Date(`${seoul}:00+09:00`).toISOString();

function draftOf(detail: GatherDetail | undefined, given: { type?: GatherType; title?: string; until?: string }): Draft {
  if (!detail) {
    return { type: given.type ?? null, title: given.title ?? "", content: "", place: "", approval: !!given.type && !!kindOf(given.type).roles, capacity: 4, when: "", until: given.until ?? "", roles: [], departure: "", destination: "", fare: "", courseNumber: null, section: null, sectionOnly: true };
  }
  const { item } = detail, at = seoulTime(item.deadline);
  return { type: item.type, title: item.title, content: detail.content, place: item.place, approval: item.approval, capacity: item.capacity, when: at, until: at.slice(0, 10), roles: item.roles.map(({ name, capacity }) => ({ name, capacity })),
    departure: item.departure ?? "", destination: item.destination ?? "", fare: item.fare ? String(item.fare) : "", courseNumber: null, section: item.section, sectionOnly: item.sectionOnly };
}

function Courses({ draft, set }: { draft: Draft; set: (patch: Partial<Draft>) => void }) {
  const { value, error, retry } = useLoad(getCourseChats), chosen = value?.find((it) => it.courseNumber === draft.courseNumber && it.section === draft.section);
  if (error) return <SectionFailed message={`내 과목을 불러오지 못했어요. ${error}`} onRetry={retry} />;
  if (!value) return <p className={s.sub}><Skeleton w="60%" /></p>;
  if (!value.length) return <p className={s.tip}>학교에서 이번 학기 성적과 수강 내역을 받으면 과목을 고를 수 있어요. <Link href="/me#grades" className={`${ui.btn} ${ui.link}`}>받으러 가기</Link></p>;
  return (
    <>
      <div className={s.picks} role="radiogroup" aria-label="과목">
        {value.map((it) => (
          <label key={`${it.courseNumber}-${it.section}`}><span><strong>{it.name}</strong><small>{it.section}분반</small></span><input type="radio" name="course" checked={it === chosen} onChange={() => set({ courseNumber: it.courseNumber, section: it.section })} /></label>
        ))}
      </div>
      <SectionOnly draft={draft} set={set} />
      <p className={s.tip}>과제를 대신 해 달라는 글은 학교 규칙을 어기는 일이라 올리면 숨겨요.</p>
    </>
  );
}
const SectionOnly = ({ draft, set }: { draft: Draft; set: (patch: Partial<Draft>) => void }) => (
  <button type="button" role="switch" aria-checked={draft.sectionOnly} className={s.toggle} onClick={() => set({ sectionOnly: !draft.sectionOnly })}>
    <span><strong>같은 분반에게만 보이기</strong><small>{draft.sectionOnly ? `${draft.section ? `${draft.section}분반` : "같은 분반"} 학생만 이 글을 볼 수 있어요` : "이 과목을 듣지 않는 학생도 볼 수 있어요"}</small></span><i aria-hidden="true" />
  </button>
);

function RoleFields({ draft, set }: { draft: Draft; set: (patch: Partial<Draft>) => void }) {
  const [name, setName] = useState<string | null>(null), { roles } = draft, left = MAX_PEOPLE - 1 - roles.reduce((sum, it) => sum + it.capacity, 0);
  const add = (role: string) => set({ roles: [...roles, { name: role, capacity: 1 }] });
  const typed = name?.trim() ?? "", taken = roles.some((it) => it.name === typed);
  return (
    <>
      <div className={s.counters}>
        {roles.map((role) => (
          <div key={role.name}>
            <Counter label={role.name} name={role.name} value={role.capacity} min={1} max={role.capacity + left} onChange={(capacity) => set({ roles: roles.map((it) => (it === role ? { ...it, capacity } : it)) })} />
            <button type="button" aria-label={`${role.name} 역할 빼기`} onClick={() => set({ roles: roles.filter((it) => it !== role) })}><Icon name="no" size={18} /></button>
          </div>
        ))}
      </div>
      {roles.length < MAX_ROLES && left > 0 ? (
        <div className={t.choose}>
          <p>역할 더하기</p>
          <div role="group" aria-label="역할 더하기">
            {ROLES[draft.type!]!.filter((it) => !roles.some((role) => role.name === it)).map((it) => <Chip key={it} onClick={() => add(it)}>{it}</Chip>)}
            <Chip selected={name !== null} onClick={() => setName(name === null ? "" : null)}>직접 적기</Chip>
          </div>
          {name === null ? null : <div className={s.addRole}><TextField label="역할 이름" placeholder="예: 자료 조사" maxLength={20} autoFocus value={name} onChange={(e) => setName(e.target.value)} /><Button disabled={!typed || taken} onClick={() => { add(typed); setName(null); }}>{taken ? "이미 있어요" : "더하기"}</Button></div>}
        </div>
      ) : null}
    </>
  );
}

/** 나가면 사라질 것. 종류만 고르면 정해지는 값은 새 글에서 뺀다 */
const written = (draft: Draft, editing: boolean) => JSON.stringify(editing ? draft : { ...draft, type: null, approval: false, capacity: 0 });

/** 글 올리기와 고치기. 올릴 때는 하나씩 묻고, detail을 주면 그 글의 내용을 한 화면에 모아 고친다. given은 공모전처럼 다른 화면에서 채워 온 값이다 */
export function GatherForm({ detail, given = {} }: { detail?: GatherDetail; given?: { type?: GatherType; title?: string; until?: string } }) {
  const router = useRouter(), goBack = useGoBack(detail ? `${GATHER}/${detail.item.id}` : GATHER), places = useLoad(getTaxiPlaces);
  const [first] = useState(() => draftOf(detail, given)), [draft, setDraft] = useKept<Draft>("draft", first), [at, setAt] = useKept("step", 0);
  const [similar, setSimilar] = useState<Gathering[]>([]), [busy, setBusy] = useState(false);
  const set = (patch: Partial<Draft>) => setDraft((now) => ({ ...now, ...patch })), { type } = draft;
  const { dialog } = useAskLeave(!busy && written(draft, !!detail) !== written(first, !!detail), detail ? "저장하지 않고 나갈까요?" : "올리지 않고 나갈까요?", detail ? "고친 내용이 사라져요." : "적은 내용이 사라져요.");

  if (!type) {
    return (
      <div className={c.form}>
        <button type="button" className={`${c.back} hit`} onClick={goBack}><Icon name="arrow" />같이 하기</button>
        <h1>무엇을 같이 할까요?</h1>
        <ul className={t.kinds}>{KINDS.map((it) => <li key={it.value}><button type="button" onClick={() => { set({ type: it.value, approval: !!it.roles, capacity: 4 }); setAt(0); }}><Icon name={it.icon} size={28} /><span><strong>{it.label}</strong><small>{it.desc}</small></span><Icon name="next" size={20} /></button></li>)}</ul>
        {dialog}
      </div>
    );
  }
  const kind = kindOf(type), flow = FLOWS[type], step = flow[at], crowd = detail && detail.item.participantCount > 1;
  const people = kind.roles ? 1 + draft.roles.reduce((sum, it) => sum + it.capacity, 0) : draft.capacity, fare = Number(draft.fare);
  const timed = draft.when.length === 16, meets = timed ? iso(draft.when) : "";
  /** 이 단계를 다 적었는지. 덜 적었으면 버튼에 할 일을 적는다 */
  const lacks: Record<Step, string | null> = {
    when: !timed ? "날짜와 시각을 골라 주세요" : !draft.place.trim() ? "만날 곳을 적어 주세요" : null,
    route: !draft.departure.trim() || !draft.destination.trim() ? "출발과 도착을 골라 주세요" : draft.departure.trim() === draft.destination.trim() ? "출발과 도착을 다르게 골라 주세요" : null,
    ride: !timed ? "떠나는 날과 시각을 골라 주세요" : !draft.place.trim() ? "만나는 곳을 적어 주세요" : null,
    similar: null, seats: fare > MAX_FARE ? "예상 요금을 다시 확인해 주세요" : null,
    roles: !draft.roles.length ? "역할을 골라 주세요" : null, course: !draft.section ? "과목을 골라 주세요" : null, place: null,
    words: !draft.title.trim() ? "제목을 적어 주세요" : !draft.content.trim() ? "소개를 적어 주세요" : null,
    how: !kind.meeting && !draft.until ? "언제까지 모을지 골라 주세요" : null,
  };
  /** 왼쪽에 보일, 지금까지 적은 것 */
  const said: Record<Step, string> = {
    when: timed ? `${whenLabel(meets)} · ${draft.place}` : "", route: `${draft.departure} → ${draft.destination}`, ride: timed ? `${whenLabel(meets)} · ${draft.place}` : "", similar: "", seats: "",
    roles: draft.roles.map((it) => `${it.name} ${it.capacity}명`).join(", "), course: draft.section ? `${draft.section}분반` : "", place: draft.place, words: draft.title, how: "",
  };

  async function send() {
    // 시간이 지난 글도 다른 내용은 고칠 수 있게, 바꾸지 않은 때는 받은 그대로 보낸다
    const seoul = kind.meeting ? draft.when : `${draft.until}T23:59`, old = detail?.item;
    const same = old && (kind.meeting ? seoulTime(old.deadline) === seoul : seoulTime(old.deadline).slice(0, 10) === draft.until);
    const body: GatherInput = { ...draft, type: type!, title: draft.title.trim(), deadline: same ? old.deadline : iso(seoul), fare: fare || null };
    setBusy(true);
    let id = old?.id;
    const ok = await attempt(async () => { if (id) await putGathering(id, body); else ({ id } = await createGathering(body)); });
    if (ok) router.replace(`${GATHER}/${id}`);
    else setBusy(false);
  }
  async function next() {
    if (busy || lacks[step]) return;
    if (at === flow.length - 1) return void send();
    if (step === "ride") {
      setBusy(true);
      let found: Gathering[] = [];
      const ok = await attempt(async () => { found = await getSimilarTaxis(draft.destination.trim(), meets); });
      setBusy(false);
      if (!ok) return;
      setSimilar(found);
      return setAt(at + (found.length ? 1 : 2));
    }
    setAt(at + 1);
  }
  function back() {
    if (at === 0) return given.type ? goBack() : set({ type: null });
    // 비슷한 글이 없어 건너뛴 단계는 돌아갈 때도 건너뛴다
    setAt(at - (flow[at - 1] === "similar" && !similar.length ? 2 : 1));
  }
  async function ride(item: Gathering) {
    setBusy(true);
    if (await attempt(() => joinGathering(item.id))) { toast("같이 타게 됐어요"); router.replace(`${GATHER}/${item.id}`); } else setBusy(false);
  }

  const names = (campus: boolean) => [...(places.value ?? [])].sort((a, b) => Number(b.campus === campus) - Number(a.campus === campus)).map((it) => it.name);
  const approval = (
    <div className={s.options} role="group" aria-label="모으는 방법 고르기">
      <button type="button" aria-pressed={!draft.approval} onClick={() => set({ approval: false })}><strong>바로 참여</strong><small>누르면 바로 들어와요</small></button>
      <button type="button" aria-pressed={draft.approval} onClick={() => set({ approval: true })}><strong>지원받아 고르기</strong><small>한마디를 보고 골라요</small></button>
    </div>
  );
  const placeField = (label: string, placeholder: string) => <TextField label={label} placeholder={placeholder} maxLength={50} value={draft.place} onChange={(e) => set({ place: e.target.value })} />;
  const counter = (max: number) => <Counter label="모을 인원 (나 포함)" name="모을 인원" value={draft.capacity} min={Math.max(2, detail?.item.participantCount ?? 0)} max={max} onChange={(capacity) => set({ capacity })} />;
  const fields: Record<Step, { title: string; sub?: string; body: ReactNode }> = {
    when: { title: type === "MEAL" ? "언제, 어디에서 먹을까요?" : "언제, 어디에서 만날까요?", body: <><DayTime dayLabel="날짜" timeLabel="시각" maxDays={MAX_DAYS} value={draft.when} onChange={(when) => set({ when })} />{placeField("만날 곳", type === "MEAL" ? "예: 학생회관 1층" : "예: 대양홀 앞 운동장")}</> },
    route: { title: "어디서 어디로 가요?", body: crowd ? <p className={s.tip}>{draft.departure}에서 {draft.destination}까지 가요. 함께 타는 학생이 있어 가는 곳은 바꿀 수 없어요.</p>
      : places.error ? <SectionFailed message={`자주 가는 곳을 불러오지 못했어요. ${places.error}`} onRetry={places.retry} /> : !places.value ? <p className={s.sub}><Skeleton w="60%" /></p>
      : <><PlacePicker label="출발" placeholder="예: 광진광장" places={names(true)} value={draft.departure} onChange={(departure) => set({ departure })} /><PlacePicker label="도착" placeholder="예: 잠실역" places={names(false)} value={draft.destination} onChange={(destination) => set({ destination })} /></> },
    ride: { title: "언제, 어디에서 만나요?", sub: "일주일 뒤까지 미리 올릴 수 있어요.", body: <><DayTime dayLabel="떠나는 날" timeLabel="떠나는 시각" maxDays={TAXI_DAYS} value={draft.when} onChange={(when) => set({ when })} />{placeField("만나는 곳", "예: 정문 앞 버스 정류장")}</> },
    similar: { title: "비슷한 시각에 같은 곳으로 가는 글이 있어요", sub: "함께 타면 더 빨리 모여요.", body: <ul className={s.rows}>{similar.map((it) => <li key={it.id} className={s.join}><TaxiRow item={it} place /><Button variant="main" disabled={busy} onClick={() => void ride(it)}>이 택시 같이 타기</Button></li>)}</ul> },
    seats: { title: "몇 명이 탈까요?", sub: "나를 포함해 4명까지 탈 수 있어요.", body: <>{counter(MAX_TAXI)}<div className={t.unit}><TextField label="예상 요금 (안 적어도 돼요)" inputMode="numeric" value={draft.fare && fare.toLocaleString("ko-KR")} onChange={(e) => set({ fare: e.target.value.replace(/\D/g, "").slice(0, 7) })} /><span aria-hidden="true">원</span></div>{fare > 0 && fare <= MAX_FARE ? <div><Shares fare={fare} capacity={draft.capacity} /><FareNote /></div> : null}</> },
    roles: { title: "어떤 사람을 찾아요?", sub: `역할마다 인원을 정해 주세요. 나까지 모두 ${people}명이에요.`, body: <RoleFields draft={draft} set={set} /> },
    course: { title: "어느 과목의 팀플이에요?", sub: "학교에서 받은 이번 학기 수강 내역에서 가져왔어요.", body: detail ? <SectionOnly draft={draft} set={set} /> : <Courses draft={draft} set={set} /> },
    place: { title: "언제, 어디에서 모여요?", sub: "아직 정하지 않았으면 비워 두고 모인 뒤에 정해도 돼요.", body: placeField("모이는 때와 곳 (안 적어도 돼요)", "예: 화·목 19:00 · 온라인") },
    words: { title: "어떤 일을 하는지 알려 주세요", body: <><TextField label="제목" placeholder={`예: ${EXAMPLES[type].title}`} maxLength={100} value={draft.title} onChange={(e) => set({ title: e.target.value })} /><label className={m.area}>소개<textarea rows={6} maxLength={2000} placeholder={EXAMPLES[type].content} value={draft.content} onChange={(e) => set({ content: e.target.value })} /></label></> },
    how: { title: kind.roles ? "어떻게 모을까요?" : "몇 명을 어떻게 모을까요?", body: <>{kind.roles ? null : counter(MAX_PEOPLE)}{detail ? null : approval}{kind.meeting ? timed ? <p className={s.sub}>{whenLabel(meets)}이 지나면 모집을 마쳐요.</p> : null : <TextField label="언제까지 모을까요?" type="date" min={dayAfter(0)} max={dayAfter(MAX_DAYS)} value={draft.until} onChange={(e) => set({ until: e.target.value })} />}</> },
  };

  if (detail) {
    const steps = flow.filter((it) => it !== "similar"), lack = steps.map((it) => lacks[it]).find(Boolean);
    return (
      <form className={`${c.form} ${t.form}`} onSubmit={(e) => { e.preventDefault(); if (!busy && !lack) void send(); }}>
        <button type="button" className={`${c.back} hit`} onClick={goBack}><Icon name="arrow" />뒤로</button>
        <h1>글 고치기</h1>
        {steps.map((it) => <div key={it} className={s.fields}>{it === "roles" ? <p className={s.sub}>{fields.roles.sub}</p> : null}{fields[it].body}</div>)}
        <div className={t.dock}><div><Button type="submit" variant="main" disabled={busy || !!lack}>{lack ?? "고친 내용 올리기"}</Button></div></div>
        {dialog}
      </form>
    );
  }
  const { title, sub, body } = fields[step], last = at === flow.length - 1, shown = flow.filter((it) => it !== "similar" || step === "similar");
  const label = lacks[step] ?? (last ? busy ? "올리고 있어요" : "올리기" : step === "similar" ? "새로 올리기" : step === "roles" ? `나까지 모두 ${people}명 · 다음` : (step === "when" || step === "ride") && timed ? `${whenLabel(meets)} · 다음` : "다음");
  return (
    <form className={`${c.form} ${s.write}`} onSubmit={(e) => { e.preventDefault(); void next(); }}>
      <button type="button" className={`${c.back} hit`} onClick={back}><Icon name="arrow" />뒤로</button>
      <p className={s.formName}>{kind.label}</p>
      <div className={s.bar}><StepBar step={at + 2} total={flow.length + 1} /></div>
      <ol className={s.steps}>
        <li><button type="button" onClick={() => { set({ type: null }); setAt(0); }}><Icon name={kind.icon} /><span><b>{kind.label}</b><small>종류 바꾸기</small></span></button></li>
        {shown.map((it) => { const index = flow.indexOf(it), done = index < at; return <li key={it}><button type="button" disabled={!done} aria-current={it === step ? "step" : undefined} onClick={() => setAt(index)}><Icon name={NAMES[it].icon} /><span><b>{NAMES[it].label}</b>{done && said[it] ? <small>{said[it]}</small> : null}</span></button></li>; })}
      </ol>
      <div className={s.fields} key={step}>
        <div><h1>{title}</h1>{sub ? <p className={s.sub}>{sub}</p> : null}</div>
        {body}
        <div className={t.dock}>{last ? <p>{type === "TAXI" ? "함께 타는 일이라" : "만나서 함께하는 일이라"} 학번, 학과, 이름의 첫 글자를 보여 줘요.</p> : null}<div><Button type="submit" variant={step === "similar" ? "neutral" : "main"} disabled={busy || !!lacks[step]}>{label}</Button></div></div>
      </div>
      {dialog}
    </form>
  );
}
