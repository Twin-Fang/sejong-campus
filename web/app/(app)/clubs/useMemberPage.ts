import { useCallback, useEffect, useState } from "react";
import { getMyClubs } from "@/lib/api";
import { attempt, reasonOf } from "@/lib/community";

/** 부원 명단과 채팅방 목록이 함께 쓰는 틀. 자료와 함께 내가 운영진인지도 읽는다. load는 화면 밖에 있는 함수여야 한다 */
export function useMemberPage<T>(clubId: string, load: (clubId: string) => Promise<T>) {
  const [found, setFound] = useState<{ data: T; managed: boolean; joined: boolean } | null>(null), [error, setError] = useState(""), [busy, setBusy] = useState(false);
  const reload = useCallback(() => Promise.all([load(clubId), getMyClubs()]).then(([data, mine]) =>
    setFound({ data, managed: mine.managed.some((it) => it.clubId === clubId), joined: mine.joined.some((it) => it.clubId === clubId) })), [clubId, load]);
  useEffect(() => { void reload().catch((err) => setError(reasonOf(err))); }, [reload]);
  /** 처리하고 목록을 다시 읽는다. 거절되면 까닭을 토스트로 알리고 false를 준다 */
  async function run(action: () => Promise<unknown>) {
    setBusy(true);
    const ok = await attempt(async () => { await action(); await reload(); });
    setBusy(false);
    return ok;
  }
  return { found, error, busy, run };
}
