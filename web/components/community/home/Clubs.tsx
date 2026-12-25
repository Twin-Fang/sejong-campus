"use client";

import Link from "next/link";
import { useState } from "react";
import { ClubLogo } from "@/app/(app)/clubs/ClubLogo";
import { Skeleton, THREE } from "@/components/Skeleton";
import { SectionFailed } from "@/components/state/AppStates";
import { getClubs, type ClubSummary } from "@/lib/api";
import { byRecruit, DIVISIONS, recruitLabel, seoulToday } from "@/lib/club";
import { daysLeft } from "@/lib/notice";
import { useLoad } from "@/lib/useLoad";
import community from "../community.module.css";
import { Head } from "./Head";
import h from "./home.module.css";

const MAX = 10;

function Recruits({ clubs, today }: { clubs: ClubSummary[]; today: string }) {
  return (
    <ul className={h.clubs}>
      {clubs.slice(0, MAX).map(({ id, name, logo, activity, recruit }) => (
        <li key={id}>
          <Link href={`/clubs/${id}`}>
            <ClubLogo name={name} logo={logo} />
            <span><strong>{name}</strong><small>{activity}</small></span>
            {/* 칸이 좁아 언제든 지원은 짧게 적는다 */}
            <em data-hot={recruit!.endsOn && daysLeft(recruit!.endsOn, today) <= 3 ? "" : undefined}>{recruit!.endsOn ? recruitLabel(recruit!, today) : "언제든 지원"}</em>
          </Link>
        </li>
      ))}
    </ul>
  );
}

function Divisions({ clubs }: { clubs: ClubSummary[] }) {
  const found = DIVISIONS.map((it) => ({ ...it, count: clubs.filter((club) => club.division === it.value).length })).filter((it) => it.count);
  return <ul className={h.divisions}>{found.map((it) => <li key={it.value}><Link href={`/clubs/find?d=${it.value}`}>{it.label} {it.count}</Link></li>)}</ul>;
}

/** 모집 중인 동아리. 없으면 분과를 보인다. always면 모집 중이어도 분과를 함께 보인다(로그인 전). */
export function Clubs({ always }: { always: boolean }) {
  const { value, error, retry } = useLoad(getClubs), [today] = useState(seoulToday);
  const { dated, anytime } = byRecruit(value ?? []), open = [...dated, ...anytime];
  return (
    <section className={h.side}>
      <Head title="동아리" more="둘러보기" href="/clubs" desc={!value ? undefined : open.length ? `지금 ${open.length}곳이 모집하고 있어요` : "모집이 시작되면 여기에 모아 드려요"} />
      {error ? <SectionFailed className={community.none} message={`동아리를 불러오지 못했어요. ${error}`} onRetry={retry} />
        : !value ? <ul className={h.clubs} inert>{THREE.map((i) => <li key={i}><div><Skeleton w="var(--logo)" h="var(--logo)" radius="full" /><span><strong><Skeleton w="5em" /></strong></span></div></li>)}</ul>
        : <>{open.length ? <Recruits clubs={open} today={today} /> : null}{always || !open.length ? <Divisions clubs={value} /> : null}</>}
    </section>
  );
}
