"use client";

import Link from "next/link";
import { useEffect, useRef, useState } from "react";
import { Chip } from "@/components/Chip";
import { Button } from "@/components/Button";
import { SaveButton } from "@/components/SaveButton";
import { Skeleton, THREE } from "@/components/Skeleton";
import sk from "@/components/Skeleton.module.css";
import { recordView, type BuildingDetail, type Cafeteria, type CampusEvent, type CampusMapData, type Facility } from "@/lib/api";
import { eventBuildings, eventStart, eventWhen, postedLabel } from "@/lib/campus";
import { useClassNote } from "@/lib/classes";
import { CLASSROOM_BUILDINGS } from "@/lib/classrooms";
import { interestLabel } from "@/lib/interests";
import { routeLabel, type Route } from "@/lib/map/route";
import s from "@/app/(app)/map/map.module.css";

export const STARTS = ["어린이대공원역", "정문", "후문"] as const;
export type DetailState = { name: string; data: BuildingDetail } | { name: string; error: string } | null;

type Props = {
  data: CampusMapData | null;
  cafeterias: Cafeteria[];
  facilities: Facility[];
  /** 건물 정보를 받지 못했을 때 */
  failed: boolean;
  /** 고른 건물 이름. null이면 처음 모습(오늘의 캠퍼스) */
  building: string | null;
  detail: DetailState;
  from: string; route: Route | null; routeReady: boolean;
  onFrom: (from: string) => void; onOpen: (name: string) => void; onBack: () => void;
  onHint: (names: string[]) => void; onReload: () => void; onRetryDetail: () => void;
};

const counts = (b: CampusMapData["buildings"][number]) =>
  [b.now ? `지금 진행 중 ${b.now}건` : "", b.upcoming ? `다가오는 행사 ${b.upcoming}건` : "", b.notices ? `공지 ${b.notices}건` : ""].filter(Boolean).join(" · ");

// 받기 전의 모습. 화면에는 덩어리를, 화면 낭독기에는 상태를 알린다
function Loading({ sub }: { sub?: boolean }) {
  return (
    <>
      <p className={sk.status} role="status">불러오고 있어요</p>
      <div inert>
        {sub ? <p className={s.sub}><Skeleton w="80%" /></p> : null}
        <h3><Skeleton w="6em" /></h3>
        {THREE.map((i) => (
          <div key={i} className={s.row}>
            <b><Skeleton w="3em" /></b>
            <span><Skeleton w="85%" /><small><Skeleton w="55%" /></small></span>
          </div>
        ))}
      </div>
    </>
  );
}

/** 관심 지도의 패널. 넓은 화면에서는 왼쪽에 떠 있고 휴대폰에서는 바텀시트다. 서버가 준 글은 글자로만 넣는다. */
export function MapPanel({ data, cafeterias, facilities, failed, building, detail, from, route, routeReady, onFrom, onOpen, onBack, onHint, onReload, onRetryDetail }: Props) {
  const root = useRef<HTMLDivElement>(null), classNote = useClassNote();
  const notes = (e: CampusEvent) => {
    const overlap = classNote(e);
    return [...(e.timeKnown ? [] : [postedLabel(e.postedAt)]), ...(e.mine ? [`내 관심: ${interestLabel(e.category)}`] : []), ...(overlap ? [overlap] : [])];
  };
  const cameFrom = useRef<string | null>(null); // 목록에서 눌렀던 줄. 돌아오면 초점을 그리로 돌려준다
  const before = useRef(building);
  const [allOpen, setAllOpen] = useState(false); // 건물로 갔다 와도 펼친 채로 둔다. 닫혀 있으면 초점을 돌려줄 수 없다
  useEffect(() => {
    if (before.current === building) return;
    before.current = building;
    const target = building !== null ? root.current?.querySelector("h2") : cameFrom.current ? root.current?.querySelector(`[data-key="${CSS.escape(cameFrom.current)}"]`) : null;
    if (target instanceof HTMLElement) target.focus({ preventScroll: true });
    if (root.current?.parentElement) root.current.parentElement.scrollTop = 0;
  }, [building]);
  const go = (key: string, name: string) => { if (building === null) cameFrom.current = key; onHint([]); onOpen(name); };
  const hover = (names: string[]) => ({
    onPointerEnter: (e: React.PointerEvent) => { if (e.pointerType === "mouse") onHint(names); }, onPointerLeave: () => onHint([]),
    onFocus: () => onHint(names), onBlur: () => onHint([]),
  });

  function listGroup(title: string, events: CampusEvent[], when: (e: CampusEvent) => string) {
    if (!events.length) return null;
    return <>
      <h3>{title}</h3>
      {events.map((e) => {
        const names = eventBuildings(e);
        return (
          <button key={e.id} type="button" className={s.row} data-key={e.id} onClick={() => go(e.id, names[0])} {...hover(names)}>
            <b>{when(e)}</b>
            <span>{e.title}<small>{[names.join(" · "), ...notes(e)].join(" · ")}</small></span>
          </button>
        );
      })}
    </>;
  }
  function hereGroup(title: string, events: CampusEvent[], when: (e: CampusEvent) => string) {
    if (!events.length) return null;
    return <>
      <h3>{title}</h3>
      {events.map((e) => {
        const names = eventBuildings(e), others = names.filter((n) => n !== building);
        return (
          <div key={e.id} className={s.row} {...hover(names)}>
            <b>{when(e)}</b>
            <span>
              <a href={e.url} target="_blank" rel="noopener noreferrer" onClick={() => recordView(e.id)}>{e.title}</a>
              {others.map((o) => <button key={o} type="button" className={s.also} onClick={() => go(e.id, o)}>{o}에서도 열림</button>)}
              {notes(e).length ? <small>{notes(e).join(" · ")}</small> : null}
            </span>
          </div>
        );
      })}
    </>;
  }

  if (building !== null) {
    const eateries = cafeterias.filter((c) => c.building === building);
    // 식당은 위 식당 구역에 이미 있다
    const places = facilities.filter((f) => f.building === building && f.category !== "식당");
    const d = detail && "data" in detail ? detail.data : null;
    return (
      <div className={s.body} ref={root}>
        <button type="button" className={s.back} onClick={onBack}>‹ 오늘의 캠퍼스</button>
        <h2 tabIndex={-1}>{building || "이름 없는 건물"}</h2>
        <div className={s.go}>
          <h3>가는 길</h3>
          <div className={s.from}>
            {STARTS.map((k) => <Chip key={k} selected={from === k} onClick={() => onFrom(from === k ? "" : k)}>{k}에서</Chip>)}
          </div>
          {from && routeReady ? <p className={s.say}>{route ? routeLabel(route) : "길 자료가 이 건물까지 닿지 않아요."}</p> : null}
        </div>
        {eateries.length ? <>
          <h3>식당</h3>
          {/* 영업시간은 건물마다 같아 한 번만 적는다 */}
          <div className={`${s.row} ${s.eat}`}>
            <Link href="/cafeteria">{eateries.map((c) => c.name).join(" · ")}<small>{eateries[0].floor}</small><small>학기중 {eateries[0].semesterHours}</small><small>방학중 {eateries[0].vacationHours}</small></Link>
          </div>
        </> : null}
        {CLASSROOM_BUILDINGS.includes(building) ? <>
          <h3>강의실</h3>
          <div className={`${s.row} ${s.eat}`}><Link href={`/classrooms?building=${encodeURIComponent(building)}`}>강의실 예약하기</Link></div>
        </> : null}
        {places.length ? <>
          <h3>편의시설</h3>
          {places.map((f) => (
            <div key={`${f.name} ${f.floor}`} className={`${s.row} ${s.eat}`}>
              <span>{f.name}<small>{[f.category, f.floor, f.phone].filter(Boolean).join(" · ")}</small></span>
            </div>
          ))}
        </> : null}
        {detail === null ? <Loading /> : null}
        {detail && "error" in detail ? <><p className={s.none} role="alert">{detail.error}</p><Button className={s.retry} onClick={onRetryDetail}>다시 시도하기</Button></> : null}
        {d ? <>
          {hereGroup("지금 진행 중", d.now, eventWhen)}
          {hereGroup("다가오는 행사", d.upcoming, eventStart)}
          {d.notices.length ? <>
            <h3>관련 공지</h3>
            {d.notices.map((n) => (
              <div key={n.id} className={`${s.row} ${s.note}`}>
                <a href={n.url} target="_blank" rel="noopener noreferrer" onClick={() => recordView(n.id)}>{n.title}<small>{interestLabel(n.category)} · 원문 보기</small></a>
                <SaveButton documentId={n.id} initial={n.saved} />
              </div>
            ))}
          </> : null}
          {d.now.length + d.upcoming.length + d.notices.length === 0 ? <p className={s.none}>이 건물에 걸린 행사나 공지가 지금은 없어요.</p> : null}
        </> : null}
      </div>
    );
  }

  const named = data?.buildings.filter((b) => b.name) ?? [];
  const linked = named.some((b) => b.now + b.upcoming + b.notices > 0);
  return (
    <div className={s.body} ref={root}>
      <h2 tabIndex={-1}>오늘의 캠퍼스</h2>
      {failed ? <>
        <p className={s.none} role="alert">행사와 공지를 불러오지 못했어요. 잠시 뒤 다시 시도해 주세요.</p>
        <Button className={s.retry} onClick={onReload}>다시 시도하기</Button>
      </> : data === null ? <Loading sub /> : <>
        <p className={s.sub}>건물을 누르거나 아래에서 골라 보세요.</p>
        {linked ? null : <p className={s.none}>아직 건물에 이어진 행사나 공지가 없어요.</p>}
        {listGroup("지금 진행 중", data.events.now, eventWhen)}
        {listGroup("다가오는 행사", data.events.upcoming, eventStart)}
        {cafeterias.length ? <>
          <h3>식당<Link href="/cafeteria" className={s.more}>메뉴 보기</Link></h3>
          {cafeterias.map((c) => (
            <button key={c.name} type="button" className={`${s.row} ${s.eat}`} data-key={c.name} onClick={() => go(c.name, c.building)} {...hover([c.building])}>
              <span>{c.name}<small>{c.building} {c.floor}</small></span>
            </button>
          ))}
        </> : null}
        <h3>강의실<Link href="/classrooms" className={s.more}>예약하기</Link></h3>
        <details className={s.all} open={allOpen} onToggle={(e) => setAllOpen(e.currentTarget.open)}>
          <summary>건물 전체 보기</summary>
          {named.map((b) => (
            <button key={b.id} type="button" data-key={b.id} onClick={() => go(b.id, b.name!)} {...hover([b.name!])}>
              {b.no !== null ? `${b.no} ` : ""}{b.name}{counts(b) ? <small>{counts(b)}</small> : null}
            </button>
          ))}
        </details>
      </>}
    </div>
  );
}
