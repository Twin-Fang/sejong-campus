import { useEffect, useState } from "react";
import { getClubs, getMyClubs, type ClubSummary } from "@/lib/api";
import { saveClub, seoulToday } from "@/lib/club";
import { reasonOf } from "@/lib/community";
import { useMaybeMe } from "@/lib/me";

/** 동아리 목록과 내가 저장한 것. 홈과 찾기가 같이 쓴다. clubs가 null이면 불러오는 중이다. */
export function useClubs() {
  const signedIn = !!useMaybeMe();
  const [clubs, setClubs] = useState<ClubSummary[] | null>(null), [saved, setSaved] = useState<string[]>([]);
  const [error, setError] = useState(""), [today] = useState(seoulToday);
  useEffect(() => {
    let alive = true;
    Promise.all([getClubs(), signedIn ? getMyClubs() : null]).then(([list, mine]) => {
      if (!alive) return;
      setSaved(mine?.saved ?? []);
      setClubs(list);
    }, (err) => { if (alive) setError(reasonOf(err)); });
    return () => { alive = false; };
  }, [signedIn]);
  async function save(id: string, next: boolean) {
    const message = await saveClub(id, next);
    setSaved((old) => (next ? [id, ...old] : old.filter((it) => it !== id)));
    return message;
  }
  return { clubs, saved, save, error, today };
}
