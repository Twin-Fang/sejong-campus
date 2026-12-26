import Link from "next/link";
import c from "@/components/community/community.module.css";
import { SaveButton } from "@/components/SaveButton";
import { Skeleton, THREE, Waiting } from "@/components/Skeleton";
import { SectionFailed } from "@/components/state/AppStates";
import type { ClubSummary } from "@/lib/api";
import { closesSoon, divisionLabel, lastDayOf, recruitEnd, recruitLabel } from "@/lib/club";
import { ClubLogo } from "./ClubLogo";
import s from "./clubs.module.css";

type Props = { club: ClubSummary; saved: boolean; save: (id: string, next: boolean) => Promise<string | void>; today: string };

/** 동아리 한 줄. 소개와 분과는 자리가 넓은 묶음(.featured)에서만 보인다. */
export function ClubRow({ club, saved, save, today }: Props) {
  const { recruit } = club, soon = recruit && closesSoon(recruit, today);
  return (
    <li>
      <Link href={`/clubs/${club.id}`} className={s.club}>
        <ClubLogo name={club.name} logo={club.logo} />
        <span>
          <strong>{club.name}</strong>
          {club.summary ? <small className={s.summary}>{club.summary}</small> : null}
          <small><span className={s.division}>{divisionLabel(club.division)} · </span>{[club.activity, club.room].filter(Boolean).join(" · ")}</small>
          {recruit && (recruit.endsOn || recruit.status === "UPCOMING") ? <em className={soon ? s.hot : undefined}>{recruitLabel(recruit, today)}{recruit.status === "OPEN" && recruit.endsTime && lastDayOf(recruit) !== today ? ` · ${recruitEnd(recruit)}` : ""}</em> : null}
        </span>
      </Link>
      <SaveButton documentId={club.id} initial={saved} change={save} />
    </li>
  );
}

export const ClubsFailed = ({ reason }: { reason: string }) => <SectionFailed className={c.none} message={`동아리를 불러오지 못했어요. ${reason}`} />;

export function ClubsWaiting() {
  return <Waiting><section className={s.section}><h2><Skeleton w="7em" /></h2><ul className={s.rows}>{THREE.map((i) => <li key={i}><Skeleton w="100%" h="76px" /></li>)}</ul></section></Waiting>;
}
