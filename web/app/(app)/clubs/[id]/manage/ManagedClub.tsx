"use client";

import { useEffect, useState, type ReactNode } from "react";
import { FormSkeleton } from "@/components/community/PostSkeleton";
import { LoadFailed } from "@/components/state/AppStates";
import { getManagedClub, getMyClubs, type Club, type ClubGrade } from "@/lib/api";
import { reasonOf } from "@/lib/community";

/** 내가 운영하는 동아리와 내 권한을 읽어 그린다. 운영진이 아니면 서버가 알려 준 까닭을 보인다 */
export function ManagedClub({ id, waiting = <FormSkeleton />, children }: { id: string; waiting?: ReactNode; children: (club: Club, setClub: (club: Club) => void, grade: ClubGrade | null) => ReactNode }) {
  const [club, setClub] = useState<Club | null>(null), [grade, setGrade] = useState<ClubGrade | null>(null), [error, setError] = useState("");
  useEffect(() => {
    let alive = true;
    Promise.all([getManagedClub(id), getMyClubs()]).then(([found, mine]) => { if (alive) { setClub(found); setGrade(mine.managed.find((it) => it.clubId === id)?.grade ?? null); } }, (err) => { if (alive) setError(reasonOf(err)); });
    return () => { alive = false; };
  }, [id]);
  if (error) return <LoadFailed title="동아리를 불러오지 못했어요" desc={error} />;
  return club ? children(club, setClub, grade) : waiting;
}
