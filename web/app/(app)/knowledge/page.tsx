"use client";

import { useMediaQuery } from "@mantine/hooks";
import Link from "next/link";
import { useCallback, useEffect, useMemo, useState } from "react";
import { GraphCanvas } from "@/components/knowledge/GraphCanvas";
import { KnowledgePanel } from "@/components/knowledge/KnowledgePanel";
import { ApiError, deleteSave, getActivity, getNotice, putSave, type Activity, type Me, type NoticeDetail } from "@/lib/api";
import { interestIcon } from "@/lib/interests";
import { dueText, hubsOf, isClosed, leavesOf, LENSES, type Leaf, type Lens, type Shape } from "@/lib/knowledge";
import { useSetMe } from "@/lib/me";
import { localDate } from "@/lib/saves";
import { useLastSeen } from "@/lib/seen";
import { toast } from "@/lib/toast";
import m from "../map/map.module.css";
import s from "./knowledge.module.css";

const SHAPE_KEY = "cg_know_shape", OTHER_ICON = "M4 10v4h3l7 4V6l-7 4z";
const SHAPES: { code: Shape; label: string }[] = [{ code: "net", label: "그물" }, { code: "col", label: "갈래" }];
const clampZoom = (z: number) => Math.min(2.2, Math.max(0.6, z));

// ponytail: 공지마다 상세를 따로 받는다. 저장이 수백 건이 되면 /api/me/activity가 조건과 서류를 함께 주게 바꾼다
const readDetails = async (ids: string[]): Promise<[string, NoticeDetail | null][]> =>
  Promise.all(ids.map((id) => getNotice(id).then((d): [string, NoticeDetail] => [id, d], (): [string, null] => [id, null])));

export default function KnowledgePage() {
  const setMe = useSetMe();
  const seen = useLastSeen("cg_know_seen");
  const [today] = useState(() => localDate());
  const [activity, setActivity] = useState<Activity | null>(null);
  const [failed, setFailed] = useState(false);
  const [details, setDetails] = useState<ReadonlyMap<string, NoticeDetail | null>>(() => new Map());
  const [lens, setLens] = useState<Lens>("interest");
  const [selected, setSelected] = useState<string | null>(null);
  const [zoom, setZoom] = useState(1);
  const narrow = useMediaQuery("(max-width: 760px)", false, { getInitialValueInEffect: false });
  // 모양은 고르기 전에는 화면 폭을 따르고, 한 번 고르면 기억한다
  const [kept, setKept] = useState(() => localStorage.getItem(SHAPE_KEY) as Shape | null);
  const shape: Shape = kept ?? (narrow ? "col" : "net");
  // 휴대폰은 시트를 내린 채로 시작한다
  const [open, setOpen] = useState(false);

  const load = useCallback(() => getActivity().then((a) => { setActivity(a); setFailed(false); }, () => setFailed(true)), []);
  useEffect(() => { void load(); }, [load]);

  const groups = useMemo(() => activity?.byCategory ?? [], [activity]);
  const leaves = useMemo(() => leavesOf(groups, seen), [groups, seen]);

  // 지원 자격과 낼 서류를 볼 때, 공지를 골랐을 때만 상세를 받는다
  const wanted = lens === "fit" || lens === "docs" || leaves.some((l) => l.id === selected);
  const missing = useMemo(() => leaves.filter((l) => !details.has(l.id)).map((l) => l.id), [leaves, details]);
  useEffect(() => {
    if (!wanted || missing.length === 0) return;
    let alive = true;
    void readDetails(missing).then((rows) => { if (alive) setDetails((prev) => new Map([...prev, ...rows])); });
    return () => { alive = false; };
  }, [wanted, missing]);

  const waiting = (lens === "fit" || lens === "docs") && missing.length > 0;
  const hubs = useMemo(() => {
    if (waiting) return [];
    const known = new Map([...details].filter((e): e is [string, NoticeDetail] => e[1] !== null));
    const categories = groups.map((g) => ({ code: g.code, label: g.label, chosen: g.chosen, icon: interestIcon(g.code) ?? OTHER_ICON }));
    return hubsOf(lens, leaves, known, categories, today);
  }, [waiting, lens, leaves, details, groups, today]);
  // 묶이지 않는 공지(마감된 것 등)는 그 기준에서 빼고 그린다
  const shown = useMemo(() => { const ids = new Set(hubs.flatMap((h) => h.ids)); return leaves.filter((l) => ids.has(l.id)); }, [hubs, leaves]);
  const closed = useMemo(() => new Set(leaves.filter((l) => isClosed(l, today, details.get(l.id) ?? undefined)).map((l) => l.id)), [leaves, details, today]);

  const pick = useCallback((id: string | null) => { setSelected(id); if (id) setOpen(true); }, []);
  // 그래프의 빈 곳을 누르면 선택이 풀리고 휴대폰에서는 시트가 내려간다
  const pickOnGraph = useCallback((id: string | null) => { pick(id); if (!id) setOpen(false); }, [pick]);
  const zoomBy = useCallback((factor: number) => setZoom((z) => clampZoom(z * factor)), []);
  useEffect(() => {
    const escape = (e: KeyboardEvent) => { if (e.key === "Escape") setSelected(null); };
    addEventListener("keydown", escape);
    return () => removeEventListener("keydown", escape);
  }, []);

  function see(next: Lens) { setLens(next); setSelected(null); setZoom(1); }
  function draw(next: Shape) { setKept(next); localStorage.setItem(SHAPE_KEY, next); setSelected(null); setZoom(1); }

  async function toggleSave(leaf: Leaf) {
    const saved = leaf.kind !== "SAVED";
    // 화면의 점은 그대로 두고 저장 표시만 바꾼다. 다음에 들어오면 서버 값을 따른다
    const mark = (kind: Leaf["kind"]) => setActivity((a) => a && { ...a, byCategory: a.byCategory.map((g) => ({ ...g, notices: g.notices.map((n) => (n.id === leaf.id ? { ...n, kind } : n)) })) });
    mark(saved ? "SAVED" : "VIEWED");
    try {
      await (saved ? putSave(leaf.id) : deleteSave(leaf.id));
      toast(saved ? "저장했어요" : "저장을 풀었어요");
    } catch (err) {
      mark(leaf.kind);
      toast(err instanceof ApiError ? err.message : "지금은 저장하지 못했어요. 잠시 뒤 다시 시도해 주세요.");
    }
  }

  async function profileSaved(me: Me) {
    const count = hubs.find((h) => h.id === selected)?.ids.length ?? 0;
    setMe(me);
    // 새 값으로 다시 판정한 뒤에 바꿔 넣어, 그래프가 비었다가 다시 그려지지 않게 한다
    setDetails(new Map(await readDetails(leaves.map((l) => l.id))));
    setSelected(null);
    toast(`저장했어요. ${count}건을 다시 확인했어요.`);
  }

  const view = open ? "open" : "closed";
  const empty = activity !== null && leaves.length === 0;
  return (
    <div className={`${m.mp} ${s.page}`} data-view={view}>
      <GraphCanvas hubs={hubs} leaves={shown} closed={closed} shape={shape} zoom={zoom} selected={selected} sheetOpen={narrow && open}
        describe={(l) => `${l.short}, ${l.kind === "SAVED" ? "저장한 공지" : "열어 본 공지"}, ${dueText(l.applyEnd, today)}`} onPick={pickOnGraph} onZoom={zoomBy} />
      <div className={`${m.ctl} ${s.ctl}`}>
        <div className={s.lens} role="group" aria-label="모아 보는 기준">
          {LENSES.map((l) => <button key={l.code} type="button" aria-pressed={lens === l.code} onClick={() => see(l.code)}>{l.label}</button>)}
        </div>
        <div className={s.shape} role="group" aria-label="그래프 모양">
          {SHAPES.map((x) => <button key={x.code} type="button" aria-pressed={shape === x.code} onClick={() => draw(x.code)}>{x.label}</button>)}
        </div>
        <div className={s.zoom} role="group" aria-label="확대와 축소">
          <button type="button" aria-label="확대" onClick={() => zoomBy(1.25)}>+</button>
          <button type="button" aria-label="축소" onClick={() => zoomBy(1 / 1.25)}>−</button>
        </div>
      </div>
      <button type="button" className={`${m.open} ${s.open}`} onClick={() => setOpen(true)}>모아서 보기</button>
      <aside className={`${m.panel} ${s.panel}`} aria-live="polite">
        <div className={m.body}>
          {failed ? (
            <><h2>내 브레인</h2><p className={m.none}>지금은 내 활동을 불러오지 못했어요. 잠시 뒤 다시 열어 주세요.</p>
              <div className={s.act}><button type="button" onClick={() => void load()}>다시 시도하기</button></div></>
          ) : !activity || waiting ? (
            <><h2>내 브레인</h2><p className={m.none}>찾고 있어요</p></>
          ) : empty ? (
            <><h2>내 브레인</h2><p className={m.sub}>저장하고 열어 본 공지가 여기서 이어져요.</p><p className={s.say}>공지를 저장하면 여기에 이어져요. 마감과 낼 서류까지 모아 드릴게요.</p>
              <div className={s.act}><Link href="/">새로 올라온 공지 보기</Link></div></>
          ) : (
            <KnowledgePanel lens={lens} hubs={hubs} leaves={leaves} selected={selected} today={today} details={details} onPick={pick} onToggleSave={toggleSave} onProfile={profileSaved} />
          )}
        </div>
      </aside>
    </div>
  );
}
