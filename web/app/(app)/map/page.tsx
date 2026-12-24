"use client";

import { useSearchParams } from "next/navigation";
import { useCallback, useEffect, useLayoutEffect, useMemo, useRef, useState } from "react";
import { CampusMap, type MapController } from "@/components/map/CampusMap";
import { MapPanel, type DetailState } from "@/components/map/MapPanel";
import { Segment } from "@/components/Segment";
import { ApiError, campusBuildings, getBuilding, getCafeterias, getCampusMap, getFacilities, type Cafeteria, type CampusMapData, type Facility } from "@/lib/api";
import { ROWS } from "@/lib/buildings";
import { eventBuildings, liveMap } from "@/lib/campus";
import { campusMarks, loadBackground, loadPaths, type Mark } from "@/lib/map/data";
import { project } from "@/lib/map/project";
import { buildNet, findRoute, type RoadNet } from "@/lib/map/route";
import s from "./map.module.css";

type View = { kind: "list" } | { kind: "closed" } | { kind: "building"; name: string };
const EMPTY: CampusMapData = { boundary: [], buildings: campusBuildings(), events: { now: [], upcoming: [] } };
const ANGLES = [{ value: "2d", label: "2D" }, { value: "3d", label: "3D" }] as const;
const DETAIL_FAILED = "이 건물의 행사와 공지를 불러오지 못했어요. 잠시 뒤 다시 시도해 주세요.";
const isNarrow = () => matchMedia("(max-width: 760px)").matches;
// 휴대폰에서는 시트를 내린 채로, 넓은 화면에서는 목록을 연 채로 쉰다
const rest = (): View => ({ kind: isNarrow() ? "closed" : "list" });

export default function MapPage() {
  const [data, setData] = useState<CampusMapData | null>(null);
  const [failed, setFailed] = useState(false);
  // 공지 상세에서 건물을 들고 오면(?building=군자관) 그 건물을 연 채로 시작한다. 모르는 건물이면 처음 모습이다
  const asked = useSearchParams().get("building");
  const [view, setView] = useState<View>(() => (asked && ROWS.some((b) => b.name === asked) ? { kind: "building", name: asked } : rest()));
  const [detail, setDetail] = useState<DetailState>(null);
  const [cafeterias, setCafeterias] = useState<Cafeteria[]>([]);
  const [facilities, setFacilities] = useState<Facility[]>([]);
  const [attempt, setAttempt] = useState(0);
  const [from, setFrom] = useState(""); // 고른 출발지는 다른 건물로 옮겨도 남는다
  const [geo, setGeo] = useState<{ net: RoadNet; marks: Mark[] } | null>(null);
  const [map, setMap] = useState<MapController | null>(null);
  const [flat, setFlat] = useState(false);
  const [noMap, setNoMap] = useState(false);
  const panel = useRef<HTMLElement>(null), gizmo = useRef<HTMLButtonElement>(null);
  // 지도 자료를 못 받았으면 고른 건물 대신 다시 시도 버튼이 있는 목록을 보인다
  const name = view.kind === "building" && !failed ? view.name : null;

  const load = useCallback(() => getCampusMap().then((d) => { setData(d); setFailed(false); }, () => { setData(EMPTY); setFailed(true); }), []);
  useEffect(() => {
    void load();
    // 못 받으면 식당 표시 없이 지도를 쓴다
    getCafeterias().then(setCafeterias, () => {});
    // 못 받으면 편의시설 구역만 보이지 않는다
    getFacilities().then(setFacilities, () => {});
    // 길 그물과 길잡이 표시. 못 받으면 가는 길만 쓰지 못한다
    Promise.all([loadBackground(), loadPaths()]).then(([bg, paths]) => setGeo({ net: buildNet(paths), marks: campusMarks(bg) }), () => {});
    const mq = matchMedia("(max-width: 760px)"), onChange = () => setView(rest());
    mq.addEventListener("change", onChange);
    return () => mq.removeEventListener("change", onChange);
  }, [load]);

  // 건물 상세. 고른 건물이 바뀐 뒤에 온 옛 응답은 버린다
  const buildingId = name === null ? undefined : data?.buildings.find((b) => b.name === name)?.id;
  useEffect(() => {
    if (name === null || !buildingId) return;
    let stale = false;
    getBuilding(buildingId).then(
      (d) => { if (!stale) setDetail({ name, data: d }); },
      (err) => {
        if (stale) return;
        const gone = err instanceof ApiError && err.status === 404;
        setDetail({ name, error: gone ? err.message : DETAIL_FAILED });
        if (gone) void load(); // 사라진 건물이면 지도를 다시 불러온다
      },
    );
    return () => { stale = true; };
  }, [name, buildingId, attempt, load]);

  const live = useMemo(() => liveMap(data?.events.now ?? []), [data]);
  const food = useMemo(() => [...new Set(cafeterias.map((c) => c.building))], [cafeterias]);
  const footprints = useMemo(() => new Map((data?.buildings ?? []).filter((b) => b.name).map((b) => [b.name!, b.polygon.map(project)])), [data]);
  // 지금 같은 행사가 열리는 다른 건물도 함께 짚는다
  const selected = useMemo(() => (name === null ? [] : [...new Set([name, ...(data?.events.now ?? []).map(eventBuildings).filter((names) => names.includes(name)).flat()])]), [name, data]);
  const route = useMemo(() => {
    const start = geo?.marks.find((m) => m.t === from), foot = name === null ? undefined : footprints.get(name);
    return geo && start && foot ? findRoute(geo.net, [start.x, start.y], foot) : null;
  }, [geo, from, name, footprints]);

  // 새로고침하거나 주소를 공유해도 보던 건물이 열리게 주소를 맞춘다. 뒤로 가기가 늘지 않게 기록은 바꾸기만 한다
  useEffect(() => {
    if (location.pathname !== "/map") return; // 다른 화면으로 넘어가는 중이다
    const next = view.kind === "building" ? `?building=${encodeURIComponent(view.name)}` : "";
    if (location.search !== next) history.replaceState(null, "", `/map${next}`);
  }, [view, asked]);

  useEffect(() => { map?.select(selected); }, [map, selected]);
  useEffect(() => { map?.route(route?.points ?? null); }, [map, route]);
  // 패널(넓은 화면)이나 시트(휴대폰)가 가린 만큼 지도를 비켜 그린다
  useLayoutEffect(() => {
    if (!map || !panel.current) return;
    const narrow = isNarrow();
    map.pad(narrow ? 0 : panel.current.offsetWidth + 16, narrow && view.kind !== "closed" ? panel.current.offsetHeight : 0);
  }, [map, view, detail, data]);

  const open = useCallback((next: string) => setView({ kind: "building", name: next }), []);
  // 건물을 누르면 그 건물로, 빈 곳을 누르면 선택이 풀린다(휴대폰에서는 시트도 내려간다)
  const pick = useCallback((picked: string | null) => setView(picked ? { kind: "building", name: picked } : rest()), []);
  const setAngle = (on2d: boolean) => { setFlat(on2d); map?.flat(on2d); };

  return (
    <main className={s.mp} data-view={view.kind}>
      <CampusMap buildings={data?.buildings ?? null} live={live} food={food} mode="explore" gizmo={gizmo} label="세종대 캠퍼스 3D 지도. 건물별 행사와 공지는 옆 목록에서도 볼 수 있어요."
        onPick={pick} onReady={setMap} onError={() => setNoMap(true)} />
      {noMap ? <p className={s.fail} role="alert">이 기기에서는 지도를 그리지 못했어요. 목록에서 건물을 골라 보세요.</p> : null}
      <p className={s.osm}>© OpenStreetMap contributors</p>
      <div className={s.ctl}>
        <Segment label="보는 각도" options={ANGLES} value={flat ? "2d" : "3d"} onChange={(next) => setAngle(next === "2d")} />
        <div className={s.zoom} role="group" aria-label="확대">
          <button type="button" aria-label="확대" onClick={() => map?.zoom(1.5)}>+</button>
          <button type="button" aria-label="축소" onClick={() => map?.zoom(1 / 1.5)}>−</button>
        </div>
      </div>
      <button type="button" ref={gizmo} className={s.gizmo} aria-label="시점. 끌면 지도가 돌고, 누르면 처음 시점으로 돌아가요. 화살표 키로도 돌려요.">
        <svg viewBox="-36 -36 72 72" aria-hidden="true">
          <ellipse rx="24" ry="24" /><line x1="0" y1="0" />
          <g data-axis="e"><text y="3.5">동</text></g><g data-axis="s"><text y="3.5">남</text></g><g data-axis="w"><text y="3.5">서</text></g>
          <g data-axis="n"><circle r="8.5" /><text y="3.5">북</text></g>
        </svg>
      </button>
      <button type="button" className={s.open} onClick={() => setView({ kind: "list" })}>오늘의 캠퍼스 보기</button>
      <aside className={s.panel} ref={panel} aria-live="polite">
        <MapPanel data={data} cafeterias={cafeterias} facilities={facilities} failed={failed} building={name} detail={detail && detail.name === name ? detail : null} from={from} route={route} routeReady={geo !== null}
          onFrom={setFrom} onOpen={open} onBack={() => setView({ kind: "list" })} onHint={(names) => map?.hint(names)}
          onReload={() => void load()} onRetryDetail={() => { setDetail(null); setAttempt((n) => n + 1); }} />
      </aside>
    </main>
  );
}
