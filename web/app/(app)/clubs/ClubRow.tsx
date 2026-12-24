import Link from "next/link";
import { Button } from "@/components/Button";
import c from "@/components/community/community.module.css";
import { SaveButton } from "@/components/SaveButton";
import { Skeleton, THREE, Waiting } from "@/components/Skeleton";
import type { ClubSummary } from "@/lib/api";
import { divisionLabel, recruitLabel } from "@/lib/club";
import { daysLeft } from "@/lib/notice";
import { ClubLogo } from "./ClubLogo";
import s from "./clubs.module.css";

type Props = { club: ClubSummary; saved: boolean; save: (id: string, next: boolean) => Promise<void>; today: string };

/** 동아리 한 줄. 소개와 분과는 자리가 넓은 묶음(.featured)에서만 보인다. */
export function ClubRow({ club, saved, save, today }: Props) {
  const { recruit } = club, soon = recruit?.status === "OPEN" && recruit.endsOn && daysLeft(recruit.endsOn, today) <= 3;
  return (
    <li>
      <Link href={`/clubs/${club.id}`} className={s.club}>
        <ClubLogo name={club.name} logo={club.logo} />
        <span>
          <strong>{club.name}</strong>
          {club.summary ? <small className={s.summary}>{club.summary}</small> : null}
          <small><span className={s.division}>{divisionLabel(club.division)} · </span>{[club.activity, club.room].filter(Boolean).join(" · ")}</small>
          {recruit && (recruit.endsOn || recruit.status === "UPCOMING") ? <em className={soon ? s.hot : undefined}>{recruitLabel(recruit, today)}</em> : null}
        </span>
      </Link>
      <SaveButton documentId={club.id} initial={saved} change={save} />
    </li>
  );
}

export const ClubsFailed = ({ reason }: { reason: string }) => <div className={c.none}><p>동아리를 불러오지 못했어요. {reason}</p><Button onClick={() => location.reload()}>다시 시도하기</Button></div>;

export function ClubsWaiting() {
  return <Waiting><section className={s.section}><h2><Skeleton w="7em" /></h2><ul className={s.rows}>{THREE.map((i) => <li key={i}><Skeleton w="100%" h="76px" /></li>)}</ul></section></Waiting>;
}
