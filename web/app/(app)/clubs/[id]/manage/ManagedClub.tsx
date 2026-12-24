"use client";

import { useEffect, useState, type ReactNode } from "react";
import { LoadFailed } from "@/components/state/AppStates";
import { getManagedClub, type Club } from "@/lib/api";
import { reasonOf } from "@/lib/community";
import s from "../../clubs.module.css";

/** 내가 운영하는 동아리를 읽어 그린다. 운영진이 아니면 서버가 알려 준 까닭을 보인다 */
export function ManagedClub({ id, children }: { id: string; children: (club: Club, setClub: (club: Club) => void) => ReactNode }) {
  const [club, setClub] = useState<Club | null>(null), [error, setError] = useState("");
  useEffect(() => {
    let alive = true;
    getManagedClub(id).then((found) => { if (alive) setClub(found); }, (err) => { if (alive) setError(reasonOf(err)); });
    return () => { alive = false; };
  }, [id]);
  if (error) return <LoadFailed title="동아리를 불러오지 못했어요" desc={error} />;
  return club ? children(club, setClub) : <div className={s.page} aria-busy="true" />;
}
