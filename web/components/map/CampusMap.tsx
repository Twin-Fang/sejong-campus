"use client";

import { useEffect, useRef, type RefObject } from "react";
import type { CampusBuilding } from "@/lib/api";
import type { LiveMap } from "@/lib/campus";
import { campusMarks, loadBackground, loadPaths } from "@/lib/map/data";
import { shapeOf } from "@/lib/map/project";
import type { Point } from "@/lib/map/route";
import "./map.css";

/** 지도를 밖에서 움직이는 손잡이. lib/map/scene.js가 준다. */
export type MapController = {
  setLive: (live: LiveMap) => void; setFood: (names: string[]) => void; select: (names: string[]) => void; pulse: (name: string) => void; hint: (names: string[]) => void; route: (points: Point[] | null) => void;
  zoom: (factor: number) => void; flat: (on: boolean) => void; pad: (left: number, bottom: number) => void; dispose: () => void;
};


// 개발에서만: 주소의 ?sun=18:30 으로 다른 시각의 지도를 본다
function entryTime(): Date {
  const now = new Date();
  if (process.env.NODE_ENV === "production") return now;
  const q = /^(\d{1,2}):(\d{2})$/.exec(new URLSearchParams(location.search).get("sun") ?? "");
  if (q) now.setHours(+q[1], +q[2], 0, 0);
  return now;
}

type Props = {
  /** null이면 아직 받는 중이고, 빈 배열이면 배경만 그린다. */
  buildings: CampusBuilding[] | null;
  live: LiveMap;
  /** 식당이 있는 건물. 행사가 없어도 "식당" 이름표를 띄운다(관심 지도) */
  food?: string[];
  /** hero는 홈(조작 없음), explore는 관심 지도(끌기, 확대, 돌리기, 건물 고르기, 보행로와 길잡이 표시) */
  mode?: "hero" | "explore";
  fitW?: number; fitH?: number;
  /** hero에서도 역, 정문, 후문, 운동장 표시를 띄운다(홈) */
  landmarks?: boolean;
  gizmo?: RefObject<HTMLElement | null>;
  label?: string;
  onNight?: (night: boolean) => void;
  onPick?: (name: string | null) => void;
  onReady?: (map: MapController | null) => void;
  /** 지도를 그리지 못했을 때(자료를 못 받았거나 WebGL이 없는 기기). 주지 않으면 조용히 넘어간다. */
  onError?: () => void;
};

/**
 * 3D 캠퍼스 지도. 글자를 먼저 띄우고 지도는 브라우저가 한가해진 뒤 불러온다.
 * 밝게 보기는 낮, 어둡게 보기는 밤으로 그린다. 낮의 해 위치는 들어온 시각으로 정한다. 화면을 떠나면 그래픽 메모리를 돌려준다.
 */
export function CampusMap({ buildings, live, food, mode = "hero", fitW, fitH, landmarks, gizmo, label, onNight, onPick, onReady, onError }: Props) {
  const ref = useRef<HTMLDivElement>(null);
  const ctl = useRef<MapController | null>(null);
  const latest = useRef({ live, food, onNight, onPick, onReady, onError });
  useEffect(() => { latest.current = { live, food, onNight, onPick, onReady, onError }; });

  useEffect(() => {
    const el = ref.current;
    if (!el || buildings === null) return;
    let gone = false;
    const idle = window.requestIdleCallback ?? ((run: () => void) => setTimeout(run, 1));
    idle(async () => {
      try {
        const explore = mode === "explore";
        const [{ mountCampusMap }, background, paths] = await Promise.all([import("@/lib/map/scene"), loadBackground(), explore ? loadPaths() : []]);
        if (gone) return;
        // 밖에서 온 자료라 모양을 확인하고, 바닥 모양이 잘못된 건물은 빼고 그린다
        const shapes = buildings.flatMap((b) => shapeOf(b) ?? []);
        const map: MapController = mountCampusMap(el, {
          background, paths, buildings: shapes, mode, time: entryTime(), fitW, fitH,
          marks: explore || landmarks ? campusMarks(background) : [], gizmo: gizmo?.current ?? null,
          onNight: (night: boolean) => latest.current.onNight?.(night), onPick: (name: string | null) => latest.current.onPick?.(name),
        });
        ctl.current = map;
        map.setLive(latest.current.live);
        map.setFood(latest.current.food ?? []);
        el.dataset.ready = "";
        latest.current.onReady?.(map);
      } catch {
        latest.current.onError?.();
      }
    });
    return () => { gone = true; latest.current.onReady?.(null); ctl.current?.dispose(); ctl.current = null; delete el.dataset.ready; };
  }, [buildings, mode, fitW, fitH, landmarks, gizmo]);

  useEffect(() => { ctl.current?.setLive(live); }, [live]);
  useEffect(() => { ctl.current?.setFood(food ?? []); }, [food]);
  return label
    ? <div ref={ref} className="cm-map" role="img" aria-label={label} />
    : <div ref={ref} className="cm-map" aria-hidden="true" />;
}
