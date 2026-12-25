import { Related } from "@/components/Related";
import { getClubs, type Club } from "@/lib/api";
import { byRecruit, divisionLabel, saveClub } from "@/lib/club";
import { useLoad } from "@/lib/useLoad";
import { ClubRow } from "./ClubRow";
import s from "./clubs.module.css";

const MAX = 3;

/** 동아리 소개 끝에서 같은 분과의 다른 동아리로 이어 준다. 모집하는 곳이 먼저다. */
export function NextClubs({ club, saved, today }: { club: Club; saved: string[]; today: string }) {
  const { value } = useLoad(getClubs);
  const { dated, anytime, upcoming, others } = byRecruit((value ?? []).filter((it) => it.division === club.division && it.id !== club.id));
  const next = [...dated, ...anytime, ...upcoming, ...others].slice(0, MAX);
  return next.length ? (
    <Related title={`${divisionLabel(club.division)}분과의 다른 동아리`}>
      <ul className={s.rows}>{next.map((it) => <ClubRow key={it.id} club={it} saved={saved.includes(it.id)} save={saveClub} today={today} />)}</ul>
    </Related>
  ) : null;
}
