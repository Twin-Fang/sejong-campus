import Link from "next/link";
import type { CampusBuilding } from "@/lib/api";
import { BUILDING_ICON } from "@/lib/map/project";
import s from "@/app/(app)/home.module.css";

/** 캠퍼스 건물: 지도에 붙은 번호와 건물 이름을 번호 순서로 보인다. 번호가 없는 건물은 건물 아이콘을 달고 끝에 온다. 줄을 누르면 지도에서 그 건물이 천천히 짙어졌다 돌아오기를 몇 번 한다. */
export function BuildingNames({ buildings, onShow }: { buildings: CampusBuilding[]; onShow: (name: string) => void }) {
  const rows = buildings.filter((b) => b.name).sort((a, b) => (a.no ?? Infinity) - (b.no ?? Infinity));
  if (rows.length === 0) return null;
  return (
    <section className={s.sec} id="buildings">
      <h2>캠퍼스 건물<Link href="/map">지도에서 보기</Link></h2>
      <ul className={s.names}>
        {rows.map((b) => (
          <li key={b.id}><button type="button" onClick={() => onShow(b.name!)}><b>{b.no ?? <svg className="gi" viewBox="0 0 24 24" aria-hidden="true"><path d={BUILDING_ICON} /></svg>}</b>{b.name}</button></li>
        ))}
      </ul>
      <p className={s.eat}><Link href="/cafeteria">교내 식당 메뉴 보기</Link></p>
      <p className={s.eat}><Link href="/classrooms">빈 강의실 예약하기</Link></p>
      <p className={s.eat}><Link href="/graduate">대학원 모집 보기</Link></p>
      <p className={s.eat}><Link href="/graduate/labs">대학원 연구실 찾기</Link></p>
    </section>
  );
}
