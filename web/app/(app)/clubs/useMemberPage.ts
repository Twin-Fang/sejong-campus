import { useCallback, useEffect, useState } from "react";
import { getMyClubs, type ClubGrade } from "@/lib/api";
import { attempt } from "@/lib/community";

/** 부원과 운영진이 보는 화면이 함께 쓰는 틀. 자료와 함께 내 권한(부원이면 null)도 읽는다. load는 렌더할 때마다 바뀌지 않는 함수여야 한다 */
export function useMemberPage<T>(clubId: string, load: (clubId: string) => Promise<T>) {
  const [found, setFound] = useState<{ data: T; grade: ClubGrade | null; managed: boolean; joined: boolean } | null>(null), [failure, setFailure] = useState<unknown>(null), [busy, setBusy] = useState(false);
  const reload = useCallback(() => Promise.all([load(clubId), getMyClubs()]).then(([data, mine]) => {
    const grade = mine.managed.find((it) => it.clubId === clubId)?.grade ?? null;
    setFound({ data, grade, managed: grade !== null, joined: mine.joined.some((it) => it.clubId === clubId) });
  }), [clubId, load]);
  useEffect(() => { void reload().catch(setFailure); }, [reload]);
  /** 처리하고 목록을 다시 읽는다. 거절되면 까닭을 토스트로 알리고 false를 준다 */
  async function run(action: () => Promise<unknown>) {
    setBusy(true);
    const ok = await attempt(async () => { await action(); await reload(); });
    setBusy(false);
    return ok;
  }
  return { found, failure, busy, run };
}
