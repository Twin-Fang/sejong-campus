"use client";

import Link from "next/link";
import { useSearchParams } from "next/navigation";
import { useState } from "react";
import a from "@/app/(app)/account.module.css";
import { Button } from "@/components/Button";
import { Icon } from "@/components/Icon";
import { Skeleton, THREE } from "@/components/Skeleton";
import { getMySeat, getReadingRoomMap, getReadingRooms, type ReadingRoomMap } from "@/lib/api";
import { useMaybeMe } from "@/lib/me";
import { SchoolConnect } from "./SchoolConnect";
import { SpaceHead } from "./SpaceHead";
import s from "./classroom.module.css";
import { useSchool } from "./useSchool";

const PATH = "/classrooms/reading";
const freeLabel = (free: number) => (free ? `${free}자리 비어 있어요` : "자리가 모두 찼어요");

/** 열람실의 빈자리와 내 좌석. 고른 열람실은 주소(?room=14)에 있다. */
export function ReadingRooms() {
  const signedIn = useMaybeMe() !== null, room = Number(useSearchParams().get("room"));
  if (room) return <RoomMap key={room} id={room} />;
  return (
    <div className={a.page}>
      <SpaceHead path={PATH} />
      {signedIn ? <MySeatSection /> : null}
      <RoomList />
    </div>
  );
}

function RoomList() {
  const rooms = useSchool(getReadingRooms, "reading-rooms");
  return (
    <section className={`${a.sec} ${s.times}`} aria-live="polite" aria-busy={rooms.loading}>
      {rooms.error ? (
        <><h2>빈자리를 불러오지 못했어요</h2><p className={a.none}>{rooms.error}</p><Button className={s.wide} onClick={rooms.reload}>다시 시도하기</Button></>
      ) : !rooms.data ? (
        <div inert><h2><Skeleton w="12em" /></h2>{THREE.map((i) => <p key={i} className={s.hint}><Skeleton h="44px" /></p>)}</div>
      ) : (
        <>
          <h2>지금 앉을 수 있는 자리가 {rooms.data.reduce((sum, r) => sum + r.free, 0)}개 있어요</h2>
          <ul className={s.reading}>
            {rooms.data.map((r) => (
              <li key={r.id}>
                <Link href={`${PATH}?room=${r.id}`}>
                  <span><b>{r.name}</b><small>전체 {r.total}자리</small></span>
                  <em data-full={r.free === 0 || undefined}>{freeLabel(r.free)}</em>
                  <Icon name="arrow" size={20} />
                </Link>
              </li>
            ))}
          </ul>
        </>
      )}
    </section>
  );
}

/** 학교 접속이 끊겼어도 빈자리는 볼 수 있게 비밀번호는 누른 뒤에 받는다. */
function MySeatSection() {
  const mine = useSchool(getMySeat, "my-seat"), [connecting, setConnecting] = useState(false);
  const seat = mine.data?.seat;
  return (
    <section className={`${a.sec} ${s.times}`} aria-live="polite" aria-busy={mine.loading}>
      <h2>내 좌석</h2>
      {mine.loading ? <p className={s.hint}><Skeleton w="70%" /></p>
        : mine.disconnected ? (
          connecting ? <SchoolConnect inline onConnected={() => { setConnecting(false); mine.reload(); }} />
            : <><p className={a.none}>학교 계정을 한 번 더 확인하면 내 좌석을 볼 수 있어요.</p><Button className={s.wide} onClick={() => setConnecting(true)}>내 좌석 보기</Button></>
        )
        : mine.error ? <><p className={a.none}>{mine.error}</p><Button className={s.wide} onClick={mine.reload}>다시 시도하기</Button></>
        : seat ? (
          <>
            <dl className={s.info}>
              <div><dt>자리</dt><dd>{seat.room} {seat.number}번</dd></div>
              {seat.time ? <div><dt>이용 시간</dt><dd>{seat.time}</dd></div> : null}
              <div><dt>연장</dt><dd>{seat.extensions}번 했어요</dd></div>
            </dl>
            <p className={s.hint}>연장과 발권 확정은 도서관에서 학교 앱으로 할 수 있어요.</p>
          </>
        )
        : <p className={a.none}>앉은 자리가 있으면 여기에 보여요.</p>}
      {mine.data?.penalty ? <p className={s.hint}>반납하지 않은 자리가 있어 이용이 제한됐어요: {mine.data.penalty}</p> : null}
    </section>
  );
}

function RoomMap({ id }: { id: number }) {
  const map = useSchool(() => getReadingRoomMap(id), `reading-room ${id}`);
  const free = map.data?.seats.filter((seat) => seat.free).length ?? 0;
  return (
    <div className={a.page} aria-busy={map.loading}>
      <Link href={PATH} className={`${s.back} ${s.backLink}`}><Icon name="arrow" size={20} />열람실 모두 보기</Link>
      {map.error ? (
        <><h1>배치도를 불러오지 못했어요</h1><p className={a.none}>{map.error}</p><Button className={s.wide} onClick={map.reload}>다시 시도하기</Button></>
      ) : !map.data ? (
        <div inert><h1><Skeleton w="8em" /></h1><p className={s.hint}><Skeleton h="320px" /></p></div>
      ) : (
        <>
          <h1>{map.data.name}</h1>
          <p className={s.lead}>{map.data.seats.length}자리 가운데 {freeLabel(free)}</p>
          <p className={s.key} aria-hidden="true"><span><i className={s.freeSeat} />비어 있어요</span><span><i className={s.takenSeat} />앉을 수 없어요</span></p>
          <SeatMap map={map.data} free={free} />
          <Button className={s.wide} onClick={map.reload}>빈자리 다시 확인하기</Button>
        </>
      )}
    </div>
  );
}

function SeatMap({ map, free }: { map: ReadingRoomMap; free: number }) {
  return (
    <div className={s.seatMap} tabIndex={0} role="region" aria-label="좌석 배치도">
      <svg style={{ minWidth: map.width * 0.85 }} viewBox={`-1 -1 ${map.width + 2} ${map.height + 2}`} role="img" aria-label={`${map.name} ${freeLabel(free)}`}>
        {map.seats.map((seat) => (
          <g key={seat.number} data-free={seat.free || undefined}>
            <rect x={seat.x + 1} y={seat.y + 1} width={33} height={34} rx={7} />
            <text x={seat.x + 17.5} y={seat.y + 23} textAnchor="middle">{seat.number}</text>
          </g>
        ))}
      </svg>
    </div>
  );
}
